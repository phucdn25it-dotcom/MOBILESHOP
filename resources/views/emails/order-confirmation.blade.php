<!doctype html>
<html lang="vi">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Thông báo từ MOBILE SHOP</title>
</head>
<body style="margin:0;background:#f5f5f7;color:#1d1d1f;font-family:Arial,sans-serif">
    <main style="max-width:600px;margin:32px auto;padding:32px;background:#fff;border-radius:16px">
        <h1 style="font-size:24px">MOBILE SHOP</h1>
        @if ($event === 'password_reset')
            <p>Bạn đã yêu cầu đặt lại mật khẩu.</p>
            <p style="font-size:28px;font-weight:bold;letter-spacing:8px">{{ $order['otp'] ?? '' }}</p>
            <p>Mã OTP có hiệu lực {{ (int) ($order['expires_in_minutes'] ?? 10) }} phút, chỉ dùng một lần. Nếu bạn không yêu cầu, hãy bỏ qua email này.</p>
        @elseif ($event === 'welcome')
            <p>Xin chào {{ $order['customer_name'] ?? 'bạn' }},</p>
            <p>Tài khoản MOBILE SHOP của bạn đã được tạo thành công.</p>
            <p>Chúng tôi sẽ gửi email này các cập nhật về đơn hàng và thanh toán của bạn.</p>
            <p>Cảm ơn bạn đã đăng ký tại MOBILE SHOP.</p>
        @else
            <p>Xin chào {{ $order['recipient'] ?? 'Quý khách' }},</p>
            <p>{{ match ($event) {
                'status_confirmed' => 'Cửa hàng đã xác nhận đơn hàng và thanh toán của bạn.',
                'status_cancelled' => 'Đơn hàng của bạn đã được hủy. Tồn kho đã được hoàn lại.',
                'payment_expired' => 'Yêu cầu thanh toán đã hết hạn. Đơn hàng được hủy và tồn kho đã được hoàn lại.',
                'status_processing' => 'Cửa hàng đang chuẩn bị sản phẩm cho đơn hàng của bạn.',
                'status_shipped' => 'Đơn hàng của bạn đã được bàn giao cho đơn vị vận chuyển.',
                'status_completed' => 'Đơn hàng của bạn đã hoàn thành. Cảm ơn bạn đã mua sắm tại cửa hàng.',
                'status_refunded' => 'Khoản thanh toán của đơn hàng đã được xác nhận hoàn tiền.',
                default => 'Cửa hàng đã tiếp nhận đơn hàng của bạn.',
            } }}</p>
            <p><strong>Mã đơn:</strong> {{ $order['number'] ?? '' }}</p>
            <p><strong>Trạng thái:</strong> {{ $order['status_label'] ?? ($order['status'] ?? 'pending') }}</p>
            <p><strong>Tổng thanh toán:</strong> {{ number_format((int) ($order['total'] ?? 0), 0, ',', '.') }} đ</p>
            @if (!empty($order['payment']['qr_image_url']) && $event === 'placed')
                <h2 style="font-size:18px">Thanh toán bằng VietQR</h2>
                <p>Quét mã và chuyển đúng số tiền trước thời hạn hiển thị:</p>
                <p><img src="{{ $order['payment']['qr_image_url'] }}" alt="Mã QR thanh toán đơn hàng" width="220" height="220"></p>
                <p><strong>Ngân hàng:</strong> {{ $order['payment']['bank'] }}</p>
                <p><strong>Số tài khoản:</strong> {{ $order['payment']['account'] }}</p>
                <p><strong>Chủ tài khoản:</strong> {{ $order['payment']['recipient'] }}</p>
                <p><strong>Nội dung:</strong> {{ $order['payment']['reference'] }}</p>
                <p><strong>Hạn thanh toán:</strong> {{ $order['payment']['expires_at'] }}</p>
            @endif
            <p>Bạn có thể đăng nhập vào tài khoản để theo dõi đơn hàng.</p>
        @endif
    </main>
</body>
</html>
