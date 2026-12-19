<?php

declare(strict_types=1);

namespace App\Tests\Integration;

use PHPUnit\Framework\TestCase;

/** Runs against a live stack, set APP_URL. */
final class HttpTest extends TestCase
{
    private string $baseUrl;

    protected function setUp(): void
    {
        $url = getenv('APP_URL');
        if ($url === false || $url === '') {
            self::markTestSkipped('APP_URL is not set');
        }
        $this->baseUrl = rtrim($url, '/');
    }

    /** @return array{int, string} */
    private function get(string $path): array
    {
        $context = stream_context_create(['http' => ['ignore_errors' => true, 'timeout' => 5]]);
        $body = file_get_contents($this->baseUrl . $path, false, $context);
        preg_match('#HTTP/\S+ (\d{3})#', $http_response_header[0] ?? '', $m);

        return [(int) ($m[1] ?? 0), (string) $body];
    }

    public function testHealthReportsDatabaseUp(): void
    {
        [$status, $body] = $this->get('/health');

        self::assertSame(200, $status, $body);
        self::assertSame('up', json_decode($body, true)['database']);
    }

    public function testNginxServesStaticFiles(): void
    {
        [$status, $body] = $this->get('/static/css/style.css');

        self::assertSame(200, $status);
        self::assertStringContainsString('font-family', $body);
    }

    public function testHomePageGoesThroughPhpFpm(): void
    {
        [$status, $body] = $this->get('/');

        self::assertSame(200, $status);
        self::assertStringContainsString('Hello from PHP-FPM', $body);
    }

    public function testOtherPhpFilesAreNotExecuted(): void
    {
        // Only index.php reaches PHP-FPM.
        [$status] = $this->get('/vendor/autoload.php');

        self::assertSame(404, $status);
    }
}
