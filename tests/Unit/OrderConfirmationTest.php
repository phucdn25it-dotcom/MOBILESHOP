<?php

namespace Tests\Unit;

use App\Mail\OrderConfirmation;
use Tests\TestCase;

class OrderConfirmationTest extends TestCase
{
    public function test_order_confirmation_renders_order_details(): void
    {
        $mail = new OrderConfirmation([
            'number' => 'PT-TEST-001',
            'status' => 'pending',
            'total' => 1250000,
            'recipient' => 'Khách thử nghiệm',
        ]);

        $html = $mail->render();

        $this->assertStringContainsString('PT-TEST-001', $html);
        $this->assertStringContainsString('1.250.000 đ', $html);
        $this->assertStringContainsString('Khách thử nghiệm', $html);
    }
}
