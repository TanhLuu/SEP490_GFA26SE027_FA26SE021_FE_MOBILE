part of 'register_page.dart';

class _RegisteredView extends StatelessWidget {
  const _RegisteredView({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return LoginScreen(
      showConnectionHeader: false,
      title: 'Kiểm tra email của bạn',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InlineAlert(
            tone: AlertTone.success,
            message:
                'Tài khoản đã được tạo. Hướng dẫn xác thực đã được gửi tới $email. '
                'Vui lòng xác thực email trước khi đăng nhập.',
          ),
          const SizedBox(height: AppSpacing.s6),
          LoginActionSurface(
            child: LoadingButton(
              label: 'Nhập mã xác thực',
              onPressed: () => context.pushReplacement(AuthRoutePaths.verifyEmail, extra: email),
            ),
          ),
          const SizedBox(height: AppSpacing.s3),
          LoadingButton(
            label: 'Đến trang đăng nhập',
            variant: LoadingButtonVariant.outline,
            onPressed: () => context.go(AuthRoutePaths.login, extra: LoginNotice.registered),
          ),
        ],
      ),
    );
  }
}
