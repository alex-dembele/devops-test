<?php

declare(strict_types=1);

namespace App\Tests\Unit;

use App\Config;
use PHPUnit\Framework\TestCase;

final class ConfigTest extends TestCase
{
    public function testDefaultsWhenEnvIsEmpty(): void
    {
        $config = Config::fromEnv([]);

        self::assertSame('local', $config->appEnv);
        self::assertFalse($config->hasDatabase());
        self::assertNull($config->dsn());
    }

    public function testTcpDsn(): void
    {
        $config = Config::fromEnv([
            'DB_NAME' => 'app',
            'DB_HOST' => 'mysql',
            'DB_PORT' => '3307',
        ]);

        self::assertSame('mysql:host=mysql;port=3307;dbname=app;charset=utf8mb4', $config->dsn());
    }

    public function testSocketWinsOverHost(): void
    {
        $config = Config::fromEnv([
            'DB_NAME' => 'app',
            'DB_HOST' => 'mysql',
            'DB_SOCKET' => '/cloudsql/proj:europe-west1:db',
        ]);

        self::assertSame(
            'mysql:unix_socket=/cloudsql/proj:europe-west1:db;dbname=app;charset=utf8mb4',
            $config->dsn(),
        );
    }

    public function testEmptyHostIsTreatedAsUnset(): void
    {
        $config = Config::fromEnv(['DB_NAME' => 'app', 'DB_HOST' => '']);

        self::assertFalse($config->hasDatabase());
    }
}
