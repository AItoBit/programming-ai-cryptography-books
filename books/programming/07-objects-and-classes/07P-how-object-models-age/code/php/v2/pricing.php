<?php
declare(strict_types=1);
final class Pricing {
    public static function quote(int $cents, int $percent): int {
        if ($cents < 0 || $cents > 1000000 || $percent < 0 || $percent > 100) {
            throw new DomainException('amount or percentage exceeds contract');
        }
        return intdiv($cents * (100 - $percent) + 99, 100);
    }
}
