<?php

interface OrderRepositoryInterface
{
}

class OrderRepository
{
    private array $orderList = [];
    private bool $enabled = true;
    private string $msg = '';
    private const MAX_RETRY_COUNT_INT = 3;

    public function removeOrder(int $orderId, bool $isNotShipped): void
    {
    }

    public function sortBy(int $a, int $b): int
    {
        return $a <=> $b;
    }
}

class SqlBuilder
{
}

class SQLExecutor
{
}
