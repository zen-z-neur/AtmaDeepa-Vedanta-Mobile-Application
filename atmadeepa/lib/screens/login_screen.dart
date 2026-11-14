import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/auth_service.dart';
import '../ui_components.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.app,
    this.isPushed = false,
    this.preserveRoute = false,
  });

  final AppController app;
  final bool isPushed;
  final bool preserveRoute;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _seekerTitleController = TextEditingController();
  final _spiritualIntentController = TextEditingController();
  final _occupationController = TextEditingController();

  String _gender = 'male';
  String? _selectedAvatar;
  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _seekerTitleController.dispose();
    _spiritualIntentController.dispose();
    _occupationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final auth = widget.app.auth;
      final AuthResult result;
      if (_isSignUp) {
        result = await auth.signUp(
          email: _emailController.text,
          password: _passwordController.text,
          displayName: _nameController.text,
          avatarUrl: _selectedAvatar,
          seekerTitle: _seekerTitleController.text.trim().isNotEmpty
              ? _seekerTitleController.text.trim()
              : 'Mumukshu (Seeker of Truth)',
          spiritualIntent: _spiritualIntentController.text.trim().isNotEmpty
              ? _spiritualIntentController.text.trim()
              : null,
          gender: _gender,
          occupation: _occupationController.text.trim().isNotEmpty
              ? _occupationController.text.trim()
              : null,
        );
      } else {
        result = await auth.signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }

      if (!mounted) return;

      if (result.success && result.user != null) {
        widget.app.completeAuth(
          result.user!,
          preserveRoute: widget.preserveRoute || widget.isPushed,
        );
        if (widget.isPushed) {
          Navigator.of(context).pop();
        }
      } else {
        setState(() {
          _errorMessage = result.errorMessage ?? 'Authentication failed.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'An unexpected error occurred: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _submitGoogle() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final auth = widget.app.auth;
      final result = await auth.signInWithGoogle();

      if (!mounted) return;

      if (result.success && result.user != null) {
        widget.app.completeAuth(
          result.user!,
          preserveRoute: widget.preserveRoute || widget.isPushed,
        );
        if (widget.isPushed) {
          Navigator.of(context).pop();
        }
      } else if (result.isCanceled) {
        if (mounted) {
          final notice =
              result.errorMessage ??
              'Google sign-in was canceled or unable to connect.';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.white, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      notice,
                      style: const TextStyle(fontSize: 13, color: Colors.white),
                    ),
                  ),
                ],
              ),
              backgroundColor: const Color(0xFF2C241D),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      } else {
        setState(() {
          _errorMessage = result.errorMessage ?? 'Google sign-in failed.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'An unexpected error occurred with Google Sign-In: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _submitFacebook() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final auth = widget.app.auth;
      final result = await auth.signInWithFacebook();

      if (!mounted) return;

      if (result.success && result.user != null) {
        widget.app.completeAuth(
          result.user!,
          preserveRoute: widget.preserveRoute || widget.isPushed,
        );
        if (widget.isPushed) {
          Navigator.of(context).pop();
        }
      } else if (result.isCanceled) {
        if (mounted) {
          final notice =
              result.errorMessage ?? 'Facebook sign-in was canceled.';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.white, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      notice,
                      style: const TextStyle(fontSize: 13, color: Colors.white),
                    ),
                  ),
                ],
              ),
              backgroundColor: const Color(0xFF2C241D),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      } else {
        setState(() {
          _errorMessage = result.errorMessage ?? 'Facebook sign-in failed.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'An unexpected error occurred with Facebook Sign-In: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _skip() {
    widget.app.skipAuth(preserveRoute: widget.preserveRoute || widget.isPushed);
    if (widget.isPushed) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: widget.isPushed
          ? PageHeader(
              title: _isSignUp ? 'Create Account' : 'Sign In',
              onBack: () => Navigator.of(context).pop(),
            )
          : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const BrandLogo(size: 72),
                    const SizedBox(height: 16),
                    AtmaText(
                      'Vedanta · ĀtmaDīpa',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: .5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    AtmaText(
                      'Your personal sanctuary for contemplative study.',
                      style: TextStyle(
                        fontSize: 14,
                        color: AtmaColors.muted(context),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 22),

                    // Mode switcher (Sign In vs Create Account)
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                          value: false,
                          label: AtmaText('Sign In'),
                          icon: Icon(Icons.login_rounded, size: 18),
                        ),
                        ButtonSegment(
                          value: true,
                          label: AtmaText('Create Account'),
                          icon: Icon(Icons.person_add_outlined, size: 18),
                        ),
                      ],
                      selected: {_isSignUp},
                      onSelectionChanged: (selection) {
                        setState(() {
                          _isSignUp = selection.first;
                          _errorMessage = null;
                        });
                      },
                    ),
                    const SizedBox(height: 20),

                    // Error banner if any
                    if (_errorMessage != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.errorContainer.withValues(
                            alpha: isDark ? .35 : .6,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: theme.colorScheme.error.withValues(
                              alpha: .5,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              color: theme.colorScheme.error,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: AtmaText(
                                _errorMessage!,
                                style: TextStyle(
                                  color: theme.colorScheme.onErrorContainer,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Input Form Panel
                    Panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_isSignUp) ...[
                            Center(
                              child: Column(
                                children: [
                                  SeekerAvatar(
                                    avatarUrl: _selectedAvatar,
                                    displayName: _nameController.text.isNotEmpty
                                        ? _nameController.text
                                        : 'Seeker',
                                    gender: _gender,
                                    size: 72,
                                    showEditBadge: true,
                                    fallbackToEmblem: false,
                                    onTap: () => showAvatarPickerSheet(
                                      context,
                                      currentAvatar: _selectedAvatar,
                                      onSelected: (newAvatar) => setState(
                                        () => _selectedAvatar = newAvatar,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  TextButton.icon(
                                    onPressed: () => showAvatarPickerSheet(
                                      context,
                                      currentAvatar: _selectedAvatar,
                                      onSelected: (newAvatar) => setState(
                                        () => _selectedAvatar = newAvatar,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 14,
                                    ),
                                    label: const AtmaText(
                                      'Choose Photo or Sacred Emblem',
                                    ),
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            AtmaText(
                              'Display Name',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _nameController,
                              textCapitalization: TextCapitalization.words,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                hintText: context.tr('e.g. Jnana Seeker'),
                                prefixIcon: const Icon(
                                  Icons.person_outline_rounded,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              validator: (val) {
                                if (_isSignUp &&
                                    (val == null || val.trim().isEmpty)) {
                                  return context.tr('Please enter your name.');
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            AtmaText(
                              'Gender / लिङ्गम्',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<String>(
                                showSelectedIcon: false,
                                segments: const [
                                  ButtonSegment(
                                    value: 'male',
                                    label: AtmaText('पुरुष (Male)'),
                                  ),
                                  ButtonSegment(
                                    value: 'female',
                                    label: AtmaText('स्त्री (Female)'),
                                  ),
                                  ButtonSegment(
                                    value: 'other',
                                    label: AtmaText('सर्व (Universal)'),
                                  ),
                                ],
                                selected: {_gender},
                                onSelectionChanged: (set) {
                                  setState(() {
                                    _gender = set.first;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(height: 14),
                            AtmaText(
                              'Occupation / वृत्तिः (Optional)',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _occupationController,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(
                                hintText: context.tr(
                                  'e.g. Student, Professional, Educator',
                                ),
                                prefixIcon: const Icon(
                                  Icons.work_outline_rounded,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            AtmaText(
                              'Spiritual Focus / Title (Optional)',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _seekerTitleController,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(
                                hintText: context.tr(
                                  'e.g. Mumukshu, Advaita Sadhaka',
                                ),
                                prefixIcon: const Icon(
                                  Icons.self_improvement_rounded,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children:
                                  [
                                    'Mumukshu',
                                    'Advaita Sadhaka',
                                    'Jnana Yoga Seeker',
                                    'Upanishad Student',
                                    'Vedanta Inquirer',
                                  ].map((title) {
                                    final isSelected =
                                        _seekerTitleController.text == title;
                                    return ChoiceChip(
                                      label: AtmaText(
                                        title,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.normal,
                                        ),
                                      ),
                                      selected: isSelected,
                                      onSelected: (selected) {
                                        setState(() {
                                          _seekerTitleController.text = selected
                                              ? title
                                              : '';
                                        });
                                      },
                                      visualDensity: VisualDensity.compact,
                                    );
                                  }).toList(),
                            ),
                            const SizedBox(height: 14),
                            AtmaText(
                              'Contemplative Aspiration / Intent (Optional)',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _spiritualIntentController,
                              maxLines: 2,
                              maxLength: 300,
                              decoration: InputDecoration(
                                hintText: context.tr(
                                  'e.g. Meditating on the Upanishads and inner freedom...',
                                ),
                                prefixIcon: const Icon(
                                  Icons.format_quote_rounded,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              buildCounter: (
                                _, {
                                required currentLength,
                                required isFocused,
                                maxLength,
                              }) => null,
                            ),
                            const SizedBox(height: 14),
                          ],

                          AtmaText(
                            'Email Address',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            decoration: InputDecoration(
                              hintText: 'seeker@vedanta.org',
                              prefixIcon: const Icon(Icons.email_outlined),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            validator: (val) {
                              if (val == null ||
                                  val.trim().isEmpty ||
                                  !val.contains('@')) {
                                return context.tr(
                                  'Please enter a valid email address.',
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),

                          AtmaText(
                            'Password',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              hintText: '••••••••',
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            validator: (val) {
                              if (val == null || val.length < 6) {
                                return context.tr(
                                  'Password must be at least 6 characters.',
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),

                          // Primary Action Button
                          SizedBox(
                            width: double.infinity,
                            child: AtmaFilledButton(
                              onPressed: _isLoading ? null : _submit,
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : AtmaText(
                                      _isSignUp ? 'Create Account' : 'Sign In',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Divider with "or"
                    Row(
                      children: [
                        Expanded(
                          child: Divider(
                            color: AtmaColors.line(context),
                            height: 1,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: AtmaText(
                            'or continue with',
                            style: TextStyle(
                              color: AtmaColors.muted(context),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Divider(
                            color: AtmaColors.line(context),
                            height: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Google Sign-In Button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _isLoading ? null : _submitGoogle,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            vertical: 13,
                            horizontal: 16,
                          ),
                          backgroundColor: isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : Colors.white,
                          side: BorderSide(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.18)
                                : Colors.black.withValues(alpha: 0.15),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const GoogleLogoIcon(size: 20),
                            const SizedBox(width: 12),
                            AtmaText(
                              'Sign in with Google',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Facebook Sign-In Button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _isLoading ? null : _submitFacebook,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            vertical: 13,
                            horizontal: 16,
                          ),
                          backgroundColor: isDark
                              ? const Color(0xFF1877F2).withValues(alpha: 0.10)
                              : const Color(0xFF1877F2).withValues(alpha: 0.05),
                          side: BorderSide(
                            color: isDark
                                ? const Color(0xFF1877F2)
                                      .withValues(alpha: 0.35)
                                : const Color(0xFF1877F2)
                                      .withValues(alpha: 0.3),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const FacebookLogoIcon(size: 20),
                            const SizedBox(width: 12),
                            AtmaText(
                              'Sign in with Facebook',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF1877F2),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Welcoming "Skip for now / Continue without login" option
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _isLoading ? null : _skip,
                        icon: const Icon(Icons.offline_bolt_outlined, size: 18),
                        label: const AtmaText('Continue without login'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Offline Guarantee & Privacy Microcopy
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 15,
                            color: AtmaColors.muted(context),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: AtmaText(
                              'AtmaDeepa is 100% offline-ready. Signing in enables encrypted cloud backup for your bookmarks and settings across devices. Your spiritual notes remain strictly private.',
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.45,
                                color: AtmaColors.muted(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The official, pixel-perfect Google 'G' icon for Google Sign-In.
class GoogleLogoIcon extends StatelessWidget {
  const GoogleLogoIcon({super.key, this.size = 20});
  final double size;

  static const String assetPath = 'assets/branding/google_logo.png';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, _, _) => CustomPaint(
        size: Size.square(size),
        painter: _OfficialGoogleLogoPainter(),
      ),
    );
  }
}

/// Precise vector fallback implementing the official Google 'G' geometry.
class _OfficialGoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 48.0;

    // 1. Red top arc
    final redPath = Path()
      ..moveTo(s * 24.0, s * 9.5)
      ..cubicTo(s * 27.54, s * 9.5, s * 30.71, s * 10.72, s * 33.21, s * 13.1)
      ..lineTo(s * 40.06, s * 6.25)
      ..cubicTo(s * 35.9, s * 2.38, s * 30.47, s * 0.0, s * 24.0, s * 0.0)
      ..cubicTo(s * 14.62, s * 0.0, s * 6.51, s * 5.38, s * 2.56, s * 13.22)
      ..lineTo(s * 10.54, s * 19.41)
      ..cubicTo(s * 12.43, s * 13.72, s * 17.74, s * 9.5, s * 24.0, s * 9.5)
      ..close();

    // 2. Blue right bar and upper curve
    final bluePath = Path()
      ..moveTo(s * 46.98, s * 24.55)
      ..cubicTo(s * 46.98, s * 22.98, s * 46.83, s * 21.46, s * 46.60, s * 20.0)
      ..lineTo(s * 24.0, s * 20.0)
      ..lineTo(s * 24.0, s * 29.02)
      ..lineTo(s * 36.94, s * 29.02)
      ..cubicTo(s * 36.36, s * 31.98, s * 34.68, s * 34.5, s * 32.16, s * 36.2)
      ..lineTo(s * 39.89, s * 42.2)
      ..cubicTo(
        s * 44.40,
        s * 38.02,
        s * 46.98,
        s * 31.84,
        s * 46.98,
        s * 24.55,
      )
      ..close();

    // 3. Yellow left lower arc
    final yellowPath = Path()
      ..moveTo(s * 10.53, s * 28.59)
      ..cubicTo(s * 10.05, s * 27.14, s * 9.77, s * 25.6, s * 9.77, s * 24.0)
      ..cubicTo(s * 9.77, s * 22.4, s * 10.04, s * 20.86, s * 10.53, s * 19.41)
      ..lineTo(s * 2.55, s * 13.22)
      ..cubicTo(s * 0.92, s * 16.46, s * 0.0, s * 20.12, s * 0.0, s * 24.0)
      ..cubicTo(s * 0.0, s * 27.88, s * 0.92, s * 31.54, s * 2.56, s * 34.78)
      ..lineTo(s * 10.53, s * 28.59)
      ..close();

    // 4. Green bottom arc
    final greenPath = Path()
      ..moveTo(s * 24.0, s * 48.0)
      ..cubicTo(s * 30.48, s * 48.0, s * 35.93, s * 45.87, s * 39.89, s * 42.19)
      ..lineTo(s * 32.16, s * 36.19)
      ..cubicTo(s * 30.01, s * 37.64, s * 27.24, s * 38.49, s * 24.0, s * 38.49)
      ..cubicTo(
        s * 17.74,
        s * 38.49,
        s * 12.43,
        s * 34.27,
        s * 10.53,
        s * 28.58,
      )
      ..lineTo(s * 2.55, s * 34.77)
      ..cubicTo(s * 6.51, s * 42.62, s * 14.62, s * 48.0, s * 24.0, s * 48.0)
      ..close();

    final redPaint = Paint()..color = const Color(0xFFEA4335);
    final bluePaint = Paint()..color = const Color(0xFF4285F4);
    final yellowPaint = Paint()..color = const Color(0xFFFBBC05);
    final greenPaint = Paint()..color = const Color(0xFF34A853);

    canvas.drawPath(redPath, redPaint);
    canvas.drawPath(bluePath, bluePaint);
    canvas.drawPath(yellowPath, yellowPaint);
    canvas.drawPath(greenPath, greenPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The official, pixel-perfect Facebook logo icon.
class FacebookLogoIcon extends StatelessWidget {
  const FacebookLogoIcon({super.key, this.size = 20});
  final double size;

  static const String assetPath = 'assets/branding/facebook_logo.png';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, _, _) => CustomPaint(
        size: Size.square(size),
        painter: _OfficialFacebookLogoPainter(),
      ),
    );
  }
}

/// Precise vector fallback implementing the authentic Meta Facebook logo geometry.
class _OfficialFacebookLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final radius = s / 2.0;

    // 1. Meta Facebook Blue circular background
    final circlePaint = Paint()
      ..color = const Color(0xFF1877F2)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawCircle(Offset(radius, radius), radius, circlePaint);

    // 2. Official 'f' brand mark path
    final whitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final path = Path()
      ..moveTo(s * 0.6958, s * 0.6528)
      ..lineTo(s * 0.7239, s * 0.5000)
      ..lineTo(s * 0.5606, s * 0.5000)
      ..lineTo(s * 0.5606, s * 0.4460)
      ..cubicTo(s * 0.5606, s * 0.3652, s * 0.5923, s * 0.3342, s * 0.6742, s * 0.3342)
      ..cubicTo(s * 0.6997, s * 0.3342, s * 0.7202, s * 0.3348, s * 0.7320, s * 0.3360)
      ..lineTo(s * 0.7320, s * 0.1975)
      ..cubicTo(s * 0.7096, s * 0.1913, s * 0.6550, s * 0.1851, s * 0.6233, s * 0.1851)
      ..cubicTo(s * 0.4562, s * 0.1851, s * 0.3792, s * 0.2640, s * 0.3792, s * 0.4342)
      ..lineTo(s * 0.3792, s * 0.5000)
      ..lineTo(s * 0.2761, s * 0.5000)
      ..lineTo(s * 0.2761, s * 0.6528)
      ..lineTo(s * 0.3792, s * 0.6528)
      ..lineTo(s * 0.3792, s * 0.9853)
      ..cubicTo(s * 0.4179, s * 0.9949, s * 0.4583, s * 1.0000, s * 0.5000, s * 1.0000)
      ..cubicTo(s * 0.5205, s * 1.0000, s * 0.5407, s * 0.9987, s * 0.5606, s * 0.9963)
      ..lineTo(s * 0.5606, s * 0.6528)
      ..close();

    canvas.drawPath(path, whitePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
