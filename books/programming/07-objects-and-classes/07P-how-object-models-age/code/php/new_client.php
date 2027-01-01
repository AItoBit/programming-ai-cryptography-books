<?php
declare(strict_types=1);
require $argv[1];
try {
    echo Pricing::quote((int)$argv[2], (int)$argv[3], $argv[4]), PHP_EOL;
} catch (DomainException $error) {
    echo 'domain-error', PHP_EOL;
}
