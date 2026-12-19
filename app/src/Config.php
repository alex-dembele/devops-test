<?php

declare(strict_types=1);

namespace App;

/** Env-based settings. Cloud Run uses a /cloudsql socket, local uses TCP. */
final class Config
{
    public function __construct(
        public readonly string $appEnv,
        public readonly string $dbName,
        public readonly string $dbUser,
        public readonly string $dbPassword,
        public readonly ?string $dbHost = null,
        public readonly int $dbPort = 3306,
        public readonly ?string $dbSocket = null,
    ) {
    }

    /**
     * @param array<string, string> $env usually getenv()
     */
    public static function fromEnv(array $env): self
    {
        return new self(
            appEnv: $env['APP_ENV'] ?? 'local',
            dbName: $env['DB_NAME'] ?? '',
            dbUser: $env['DB_USER'] ?? '',
            dbPassword: $env['DB_PASSWORD'] ?? '',
            dbHost: self::nonEmpty($env['DB_HOST'] ?? null),
            dbPort: (int) ($env['DB_PORT'] ?? 3306),
            dbSocket: self::nonEmpty($env['DB_SOCKET'] ?? null),
        );
    }

    public function hasDatabase(): bool
    {
        return $this->dbName !== '' && ($this->dbHost !== null || $this->dbSocket !== null);
    }

    /** Socket wins over host. */
    public function dsn(): ?string
    {
        if (!$this->hasDatabase()) {
            return null;
        }

        if ($this->dbSocket !== null) {
            return sprintf('mysql:unix_socket=%s;dbname=%s;charset=utf8mb4', $this->dbSocket, $this->dbName);
        }

        return sprintf('mysql:host=%s;port=%d;dbname=%s;charset=utf8mb4', $this->dbHost, $this->dbPort, $this->dbName);
    }

    private static function nonEmpty(?string $value): ?string
    {
        return ($value === null || $value === '') ? null : $value;
    }
}
