<?php

declare(strict_types=1);

// Front controller.

use App\App;
use App\Config;
use App\Database;

require __DIR__ . '/../vendor/autoload.php';

$config = Config::fromEnv(getenv());
$app = new App($config, static fn (): bool => Database::ping($config));

$path = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?: '/';
$app->handle($path)->send();
