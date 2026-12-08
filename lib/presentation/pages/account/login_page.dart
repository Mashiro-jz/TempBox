// lib/presentation/pages/login_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:temp_box/core/theme/app_palette.dart';
import 'package:temp_box/core/widgets/error_card.dart';
import 'package:temp_box/core/widgets/gradient_button.dart';
import 'package:temp_box/core/widgets/theme_toggle_button.dart';
import 'package:temp_box/presentation/providers/auth_provider.dart';
import '../routing/app_router.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _addressController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocus = FocusNode();

  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;
  String? _nameError;
  String? _passwordError;

  @override
  void dispose() {
    _addressController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _nameError = null;
      _passwordError = null;
      _errorMessage = null;
    });

    final address = _addressController.text.trim();
    final password = _passwordController.text.trim();

    bool hasError = false;

    if (address.isEmpty) {
      _nameError = "Adres email nie może być pusty";
      hasError = true;
    } else if (!RegExp(r"^[\w.-]+@[\w.-]+\.[a-zA-Z]{2,}$").hasMatch(address)) {
      _nameError = "Niepoprawny format adresu email";
      hasError = true;
    }

    if (password.isEmpty) {
      _passwordError = "Hasło nie może być puste";
      hasError = true;
    }

    if (hasError) {
      setState(() {});
      return;
    }

    setState(() => _isLoading = true);

    // Wywołanie logowania przez authProvider
    await ref
        .read(authProvider.notifier)
        .login(address: address, password: password);

    // Po logowaniu sprawdzamy stan
    final authState = ref.read(authProvider);

    if (authState.error != null && mounted) {
      final errorString = authState.error!;
      String userMessage;

      if (errorString.contains("Invalid credentials")) {
        userMessage = "Nieprawidłowy adres email lub hasło.";
      } else {
        userMessage = "Logowanie nie powiodło się. Spróbuj ponownie później.";
      }

      setState(() {
        _errorMessage = userMessage;
      });
    }

    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: BackButton(onPressed: () => context.go(RouteNames.auth)),
        actions: const [ThemeToggleButton(), SizedBox(width: 4)],
      ),
      body: Stack(
        children: [
          // Subtelna poświata w tle
          Positioned(
            top: -140,
            left: -60,
            right: -60,
            child: IgnorePointer(
              child: Container(
                height: 380,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: 0.8,
                    colors: [
                      AppPalette.primary.main.withValues(alpha: 0.28),
                      AppPalette.primary.main.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: AutofillGroup(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // ---------- Logo ----------
                        Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            gradient: AppPalette.gradient.primaryGradient,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: AppPalette.primary.main.withValues(
                                  alpha: 0.4,
                                ),
                                blurRadius: 28,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.mark_email_unread_rounded,
                            color: Colors.white,
                            size: 38,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          "TempBox",
                          style: textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "Zaloguj się, aby kontynuować",
                          style: textTheme.bodyMedium?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 32),

                        // ---------- Formularz ----------
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextField(
                                  controller: _addressController,
                                  enabled: !_isLoading,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.email],
                                  onSubmitted: (_) =>
                                      _passwordFocus.requestFocus(),
                                  decoration: InputDecoration(
                                    hintText: "Adres email",
                                    prefixIcon: const Icon(
                                      Icons.alternate_email_rounded,
                                    ),
                                    errorText: _nameError,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TextField(
                                  controller: _passwordController,
                                  focusNode: _passwordFocus,
                                  enabled: !_isLoading,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [AutofillHints.password],
                                  onSubmitted: (_) => _login(),
                                  decoration: InputDecoration(
                                    hintText: "Hasło",
                                    prefixIcon: const Icon(
                                      Icons.lock_outline_rounded,
                                    ),
                                    suffixIcon: IconButton(
                                      tooltip: _obscurePassword
                                          ? "Pokaż hasło"
                                          : "Ukryj hasło",
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                      ),
                                      onPressed: () => setState(
                                        () => _obscurePassword =
                                            !_obscurePassword,
                                      ),
                                    ),
                                    errorText: _passwordError,
                                  ),
                                ),
                                const SizedBox(height: 22),
                                GradientButton(
                                  label: "Zaloguj się",
                                  loading: _isLoading,
                                  onPressed: _login,
                                ),

                                // Błędy z repozytorium / serwera
                                if (_errorMessage != null) ...[
                                  const SizedBox(height: 16),
                                  ErrorCard(
                                    message: _errorMessage!,
                                    onRetry: () =>
                                        setState(() => _errorMessage = null),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
