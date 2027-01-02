<?php
declare(strict_types=1);

function number(mixed $n, int $limit): int {
    if (!is_int($n) || $n < 0 || $n > $limit) {
        throw new InvalidArgumentException("bounded integer required");
    }
    return $n;
}

function parse_invoice(mixed $raw): array {
    if (!$raw instanceof stdClass) {
        throw new InvalidArgumentException("invalid invoice fields");
    }
    $keys = array_keys(get_object_vars($raw));
    sort($keys);
    if ($keys !== ["discount_bp", "items", "tax_bp"] || !is_array($raw->items) || count($raw->items) > 50) {
        throw new InvalidArgumentException("invalid invoice fields");
    }
    $lines = [];
    foreach ($raw->items as $item) {
        if (!is_array($item) || count($item) !== 2) {
            throw new InvalidArgumentException("invalid line");
        }
        $lines[] = [number($item[0],100), number($item[1],100000)];
    }
    return [$lines, number($raw->discount_bp,10000), number($raw->tax_bp,10000)];
}

function result(int $gross, int $discount, int $tax): array {
    return ["accepted" => true, "gross" => $gross, "discount" => $discount,
            "tax" => $tax, "total" => $gross - $discount + $tax];
}

function legacy(array $lines, int $discountBp, int $taxBp): array {
    $gross = 0;
    foreach ($lines as [$quantity,$cents]) {
        $gross += $quantity * $cents;
    }
    $discount = intdiv($gross * $discountBp + 5000,10000);
    $tax = intdiv(($gross - $discount) * $taxBp + 5000,10000);
    return result($gross,$discount,$tax);
}

function gross_cents(array $lines): int {
    return array_sum(array_map(fn($line) => $line[0] * $line[1],$lines));
}

function extracted_subtotal(array $lines, int $discountBp, int $taxBp): array {
    $gross = gross_cents($lines);
    $discount = intdiv($gross * $discountBp + 5000,10000);
    $tax = intdiv(($gross - $discount) * $taxBp + 5000,10000);
    return result($gross,$discount,$tax);
}

function percentage(int $amount, int $basisPoints): int {
    return intdiv($amount * $basisPoints + 5000,10000);
}

function refactored(array $lines, int $discountBp, int $taxBp): array {
    $gross = gross_cents($lines);
    $discount = percentage($gross,$discountBp);
    $tax = percentage($gross - $discount,$taxBp);
    return result($gross,$discount,$tax);
}

if (PHP_INT_SIZE < 8) {
    fwrite(STDERR,"64-bit PHP required\n");
    exit(65);
}
$functions = ["legacy" => "legacy","subtotal" => "extracted_subtotal","refactored" => "refactored"];
$fn = $functions[$argv[1] ?? ""] ?? null;
if ($fn === null) {
    exit(64);
}
while (($line = fgets(STDIN)) !== false) {
    try {
        $answer = $fn(...parse_invoice(json_decode($line, false, 64, JSON_THROW_ON_ERROR)));
    } catch (InvalidArgumentException | JsonException $error) {
        $answer = ["accepted" => false];
    }
    echo json_encode($answer, JSON_THROW_ON_ERROR), "\n";
}
