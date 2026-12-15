<?php
function inception_secret(string $path): string {
    $contents = @file_get_contents($path);
    $secret = $contents === false ? '' : rtrim($contents, "\r\n");
    if ($secret === '') {
        throw new RuntimeException('Missing or empty secret: ' . $path);
    }
    return $secret;
}

define('DB_NAME', getenv('DB_NAME'));
define('DB_USER', getenv('DB_USER'));
define('DB_PASSWORD', inception_secret('/run/inception/db_pwd'));
define('DB_HOST', getenv('DB_HOST'));
define('DB_CHARSET', 'utf8mb4');
define('DB_COLLATE', '');

$auth_seed = inception_secret('/run/inception/wp_auth_seed');
foreach ([
    'AUTH_KEY', 'SECURE_AUTH_KEY', 'LOGGED_IN_KEY', 'NONCE_KEY',
    'AUTH_SALT', 'SECURE_AUTH_SALT', 'LOGGED_IN_SALT', 'NONCE_SALT',
] as $key) {
    define($key, hash_hmac('sha256', $key, $auth_seed));
}
unset($auth_seed, $key);

$table_prefix = 'wp_';
define('WP_DEBUG', false);

$redis_host = getenv('WP_REDIS_HOST');
define('WP_REDIS_HOST', $redis_host ?: '127.0.0.1');
define('WP_REDIS_DISABLED', !$redis_host);

if (!defined('ABSPATH')) {
    define('ABSPATH', __DIR__ . '/');
}
require_once ABSPATH . 'wp-settings.php';
