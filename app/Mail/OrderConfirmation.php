<?php

namespace App\Mail;

use Illuminate\Mail\Mailable;

class OrderConfirmation extends Mailable
{
    public function __construct(public array $order)
    {
    }

    public function build(): self
    {
        $event = $this->order['event'] ?? 'placed';
        $subject = match ($event) {
            'password_reset' => 'Mã OTP đặt lại mật khẩu - MOBILE SHOP',
            'status_confirmed' => 'Đơn hàng đã được xác nhận - '.$this->order['number'],
            'status_cancelled' => 'Đơn hàng đã bị hủy - '.$this->order['number'],
            'payment_expired' => 'Yêu cầu thanh toán đã hết hạn - '.$this->order['number'],
            'status_processing' => 'Đơn hàng đang được chuẩn bị - '.$this->order['number'],
            'status_shipped' => 'Đơn hàng đang được giao - '.$this->order['number'],
            'status_completed' => 'Đơn hàng đã hoàn thành - '.$this->order['number'],
            'status_refunded' => 'Thanh toán đã được hoàn tiền - '.$this->order['number'],
            'welcome' => 'Chào mừng bạn đến với MOBILE SHOP',
            default => 'Xác nhận đơn hàng '.$this->order['number'],
        };

        return $this->subject($subject)
            ->view('emails.order-confirmation', ['order' => $this->order, 'event' => $event]);
    }
}
