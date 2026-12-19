<?php

declare(strict_types=1);

namespace App;

use Closure;

/** Tiny router. DB probe injected for tests. */
final class App
{
    /** @param Closure(): bool $dbProbe */
    public function __construct(
        private readonly Config $config,
        private readonly Closure $dbProbe,
    ) {
    }

    public function handle(string $path): Response
    {
        return match (rtrim($path, '/') ?: '/') {
            '/' => $this->home(),
            '/health' => $this->health(),
            default => new Response(404, 'text/plain; charset=utf-8', "Not found\n"),
        };
    }

    private function home(): Response
    {
        $env = htmlspecialchars($this->config->appEnv, ENT_QUOTES);
        $db = $this->databaseState();

        $html = <<<HTML
            <!DOCTYPE html>
            <html lang="en">
            <head>
              <meta charset="utf-8">
              <title>DevOps Engineer App</title>
              <link rel="stylesheet" href="/static/css/style.css">
            </head>
            <body>
              <main>
                <img src="/static/img/logo.svg" alt="" width="64" height="64">
                <h1>Hello from PHP-FPM on Cloud Run</h1>
                <p>Environment: <strong>{$env}</strong></p>
                <p>Database: <span class="db db-{$db}">{$db}</span></p>
                <p>PHP {$this->phpVersion()}</p>
              </main>
            </body>
            </html>
            HTML;

        return new Response(200, 'text/html; charset=utf-8', $html);
    }

    private function health(): Response
    {
        $db = $this->databaseState();
        // 503 only if a configured DB is down.
        $status = $db === 'down' ? 503 : 200;

        $body = json_encode([
            'status' => $status === 200 ? 'ok' : 'degraded',
            'env' => $this->config->appEnv,
            'database' => $db,
        ], JSON_THROW_ON_ERROR);

        return new Response($status, 'application/json', $body);
    }

    private function databaseState(): string
    {
        if (!$this->config->hasDatabase()) {
            return 'not_configured';
        }

        return ($this->dbProbe)() ? 'up' : 'down';
    }

    private function phpVersion(): string
    {
        return PHP_MAJOR_VERSION . '.' . PHP_MINOR_VERSION;
    }
}
