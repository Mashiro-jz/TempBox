// lib/presentation/pages/register_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:temp_box/core/theme/app_palette.dart';
import 'package:temp_box/core/widgets/error_card.dart';
import 'package:temp_box/core/widgets/gradient_button.dart';
import 'package:temp_box/core/widgets/theme_toggle_button.dart';
import 'package:temp_box/presentation/providers/auth_provider.dart';
import '../routing/app_router.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _nameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocus = FocusNode();

  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _nameError;
  String? _passwordError;
  String? _registerError;

  @override
  void dispose() {
    _nameController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();

    final name = _nameController.text.trim();
    final password = _passwordController.text.trim();

    setState(() {
      _nameError = name.isEmpty ? "Nazwa nie może być pusta" : null;
      _passwordError = password.isEmpty ? "Hasło nie może być puste" : null;
      _registerError = null;
    });

    if (_nameError != null || _passwordError != null) return;

    setState(() => _isLoading = true);

    try {
      // Wywołujemy logikę rejestracji przez authProvider
      final domains = await ref
          .read(accountRepositoryProvider)
          .getAvailableDomains();
      if (domains.isEmpty) {
        throw StateError("Nie znaleziono dostępnych domen pocztowych.");
      }
      final domain = domains.first.domain;

      await ref
          .read(authProvider.notifier)
          .register(username: name, password: password, domain: domain);

      final authState = ref.read(authProvider);
      if (authState.error != null) {
        if (mounted) {
          setState(
            () => _registerError =
                "Rejestracja nie powiodła się: ${authState.error}",
          );
        }
        return;
      }
      final user = authState.user;
      if (user == null) {
        throw StateError("Rejestracja nie zwróciła utworzonego konta.");
      }

      if (mounted) {
        // Pokaż adres w snackbarze
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Zarejestrowano! Twój email to: ${user.address}\n"
              "Możesz go zobaczyć w ustawieniach.",
            ),
          ),
        );

        context.go(RouteNames.mailBox);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _registerError = "Rejestracja nie powiodła się: $e");
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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
                      AppPalette.primary.secondary.withValues(alpha: 0.26),
                      AppPalette.primary.secondary.withValues(alpha: 0.0),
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
                            Icons.person_add_alt_1_rounded,
                            color: Colors.white,
                            size: 36,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          "Utwórz konto",
                          style: textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "Zacznij korzystać z TempBox",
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
                                  controller: _nameController,
                                  enabled: !_isLoading,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [
                                    AutofillHints.newUsername,
                                  ],
                                  onSubmitted: (_) =>
                                      _passwordFocus.requestFocus(),
                                  decoration: InputDecoration(
                                    hintText: "Nazwa konta",
                                    helperText:
                                        "Adres email powstanie z tej nazwy",
                                    prefixIcon: const Icon(
                                      Icons.person_outline_rounded,
                                    ),
                                    errorText: _nameError,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _passwordController,
                                  focusNode: _passwordFocus,
                                  enabled: !_isLoading,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [
                                    AutofillHints.newPassword,
                                  ],
                                  onSubmitted: (_) => _register(),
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
                                  label: "Zarejestruj się",
                                  loading: _isLoading,
                                  onPressed: _register,
                                ),
                                if (_registerError != null) ...[
                                  const SizedBox(height: 16),
                                  ErrorCard(
                                    message: _registerError!,
                                    onRetry: () =>
                                        setState(() => _registerError = null),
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
