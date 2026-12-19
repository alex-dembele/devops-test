<?php

declare(strict_types=1);

namespace App\Tests\Unit;

use App\App;
use App\Config;
use PHPUnit\Framework\TestCase;

final class AppTest extends TestCase
{
    private function app(bool $dbUp, bool $withDb = true): App
    {
        $env = $withDb ? ['APP_ENV' => 'test', 'DB_NAME' => 'app', 'DB_HOST' => 'db'] : ['APP_ENV' => 'test'];

        return new App(Config::fromEnv($env), static fn (): bool => $dbUp);
    }

    public function testHomePage(): void
    {
        $response = $this->app(true)->handle('/');

        self::assertSame(200, $response->status);
        self::assertStringContainsString('Hello from PHP-FPM', $response->body);
        self::assertStringContainsString('/static/css/style.css', $response->body);
    }

    public function testHealthOkWhenDatabaseIsUp(): void
    {
        $response = $this->app(true)->handle('/health');

        self::assertSame(200, $response->status);
        self::assertSame(
            ['status' => 'ok', 'env' => 'test', 'database' => 'up'],
            json_decode($response->body, true),
        );
    }

    public function testHealthReturns503WhenDatabaseIsDown(): void
    {
        $response = $this->app(false)->handle('/health');

        self::assertSame(503, $response->status);
        self::assertSame('down', json_decode($response->body, true)['database']);
    }

    public function testHealthOkWithoutDatabase(): void
    {
        $response = $this->app(false, withDb: false)->handle('/health/');

        self::assertSame(200, $response->status);
        self::assertSame('not_configured', json_decode($response->body, true)['database']);
    }

    public function testUnknownPathIs404(): void
    {
        self::assertSame(404, $this->app(true)->handle('/nope')->status);
    }
}
