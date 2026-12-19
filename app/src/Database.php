<?php

declare(strict_types=1);

namespace App;

use PDO;
use PDOException;

final class Database
{
    /** SELECT 1, false on any error. */
    public static function ping(Config $config): bool
    {
        $dsn = $config->dsn();
        if ($dsn === null) {
            return false;
        }

        try {
            $pdo = new PDO($dsn, $config->dbUser, $config->dbPassword, [
                PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
                PDO::ATTR_TIMEOUT => 2,
            ]);

            return $pdo->query('SELECT 1')->fetchColumn() == 1;
        } catch (PDOException $e) {
            error_log('Database ping failed: ' . $e->getMessage());

            return false;
        }
    }
}
