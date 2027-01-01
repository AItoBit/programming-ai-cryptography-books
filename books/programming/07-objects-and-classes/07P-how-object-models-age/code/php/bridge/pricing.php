<?php
declare(strict_types=1);
final class Pricing {
    public static function quote(int $cents, int $percent, string $rounding = 'floor'): int {
        if ($cents < 0 || $cents > 1000000 || $percent < 0 || $percent > 100) {
            throw new DomainException('amount or percentage exceeds contract');
        }
        $scaled = $cents * (100 - $percent);
        return match ($rounding) {
            'floor' => intdiv($scaled, 100),
            'ceil' => intdiv($scaled + 99, 100),
            default => throw new DomainException('unknown rounding policy'),
        };
    }
}
