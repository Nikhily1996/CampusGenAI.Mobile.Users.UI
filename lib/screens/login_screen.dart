import 'package:material_ui/material_ui.dart';

import '../models/auth_models.dart';
import '../state/auth_session_controller.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.controller});

  final AuthSessionController controller;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _baseUrlController;
  late final TextEditingController _emailController;
  late final TextEditingController _schoolCodeController;
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _showServerSettings = false;

  @override
  void initState() {
    super.initState();
    _baseUrlController = TextEditingController(text: widget.controller.baseUrl);
    _emailController = TextEditingController(text: widget.controller.lastEmail);
    _schoolCodeController = TextEditingController(
      text: widget.controller.lastSchoolCode,
    );
  }

  @override
  void dispose() {
    _baseUrlController.dispose();
    _emailController.dispose();
    _schoolCodeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _applyServerUrl() async {
    await widget.controller.updateBaseUrl(_baseUrlController.text);
  }

  Future<void> _discoverSchools() async {
    await _applyServerUrl();
    await widget.controller.discoverSchools(_emailController.text);
    final schools = widget.controller.discoveredSchools;
    if (schools.length == 1 && mounted) {
      _schoolCodeController.text = schools.first.schoolCode;
    }
  }

  Future<void> _submitLogin() async {
    if (!_formKey.currentState!.validate()) return;
    await _applyServerUrl();
    await widget.controller.signIn(
      schoolCode: _schoolCodeController.text.trim().toUpperCase(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(theme, colorScheme),
                      const SizedBox(height: 24),
                      _buildServerSettingsCard(ctrl, theme, colorScheme),
                      const SizedBox(height: 16),
                      Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(color: colorScheme.outlineVariant),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'End-User Sign In',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Sign in with your school email and password.',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                TextFormField(
                                  key: const Key('emailField'),
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  autofillHints: const [AutofillHints.email],
                                  decoration: InputDecoration(
                                    labelText: 'Email Address',
                                    hintText: 'parent@school.edu',
                                    prefixIcon: const Icon(Icons.email_outlined),
                                    suffixIcon: ctrl.isDiscoveringSchools
                                        ? const Padding(
                                            padding: EdgeInsets.all(12),
                                            child: SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            ),
                                          )
                                        : TextButton(
                                            onPressed: ctrl.isBusy
                                                ? null
                                                : _discoverSchools,
                                            child: const Text('Find School'),
                                          ),
                                    border: const OutlineInputBorder(),
                                  ),
                                  validator: (value) {
                                    final text = value?.trim() ?? '';
                                    if (text.isEmpty || !text.contains('@')) {
                                      return 'Enter a valid email address';
                                    }
                                    return null;
                                  },
                                ),
                                if (ctrl.discoveredSchools.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  _buildDiscoveredSchools(
                                    ctrl.discoveredSchools,
                                    theme,
                                  ),
                                ],
                                const SizedBox(height: 16),
                                TextFormField(
                                  key: const Key('schoolCodeField'),
                                  controller: _schoolCodeController,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  decoration: const InputDecoration(
                                    labelText: 'School Code',
                                    hintText: 'GREENVALLEY',
                                    prefixIcon: Icon(Icons.school_outlined),
                                    border: OutlineInputBorder(),
                                  ),
                                  validator: (value) {
                                    if ((value?.trim() ?? '').isEmpty) {
                                      return 'School code is required';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  key: const Key('passwordField'),
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  autofillHints: const [AutofillHints.password],
                                  decoration: InputDecoration(
                                    labelText: 'Password',
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    suffixIcon: IconButton(
                                      tooltip: _obscurePassword
                                          ? 'Show password'
                                          : 'Hide password',
                                      onPressed: () {
                                        setState(() {
                                          _obscurePassword = !_obscurePassword;
                                        });
                                      },
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                      ),
                                    ),
                                    border: const OutlineInputBorder(),
                                  ),
                                  validator: (value) {
                                    if ((value ?? '').isEmpty) {
                                      return 'Password is required';
                                    }
                                    return null;
                                  },
                                  onFieldSubmitted: (_) => _submitLogin(),
                                ),
                                if (ctrl.errorMessage != null) ...[
                                  const SizedBox(height: 16),
                                  _buildErrorBanner(
                                    ctrl.errorMessage!,
                                    colorScheme,
                                  ),
                                ],
                                const SizedBox(height: 20),
                                FilledButton.icon(
                                  key: const Key('signInButton'),
                                  onPressed: ctrl.isBusy ? null : _submitLogin,
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                  ),
                                  icon: ctrl.isBusy
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.login),
                                  label: Text(
                                    ctrl.isBusy
                                        ? 'Authenticating...'
                                        : 'Sign In',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(ThemeData theme, ColorScheme colorScheme) {
    return Column(
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(
            Icons.verified_user_outlined,
            size: 36,
            color: colorScheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'CampusGenAI Portal',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            'Parents & Students App',
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.onSecondaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildServerSettingsCard(
    AuthSessionController ctrl,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          ListTile(
            dense: true,
            leading: const Icon(Icons.dns_outlined, size: 20),
            title: Text(
              'GateKeeper API: ${ctrl.baseUrl}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            trailing: IconButton(
              tooltip: 'Configure GateKeeper API URL',
              onPressed: () {
                setState(() {
                  _showServerSettings = !_showServerSettings;
                });
              },
              icon: Icon(
                _showServerSettings
                    ? Icons.keyboard_arrow_up
                    : Icons.settings_outlined,
              ),
            ),
          ),
          if (_showServerSettings)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _baseUrlController,
                    decoration: const InputDecoration(
                      labelText: 'GateKeeper Base URL',
                      hintText: 'http://10.0.2.2:5293',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        label: const Text('Emulator (10.0.2.2:5293)'),
                        onPressed: () {
                          _baseUrlController.text =
                              AuthSessionController.defaultEmulatorBaseUrl;
                          _applyServerUrl();
                        },
                      ),
                      ActionChip(
                        label: const Text('Localhost (:5293)'),
                        onPressed: () {
                          _baseUrlController.text = 'http://localhost:5293';
                          _applyServerUrl();
                        },
                      ),
                      FilledButton.tonal(
                        onPressed: _applyServerUrl,
                        child: const Text('Save URL'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDiscoveredSchools(
    List<SchoolDiscoveryItem> schools,
    ThemeData theme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select your school:',
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: schools
              .map(
                (s) => ChoiceChip(
                  label: Text('${s.schoolName} (${s.schoolCode}) • ${s.userType}'),
                  selected:
                      _schoolCodeController.text.trim().toUpperCase() ==
                      s.schoolCode.toUpperCase(),
                  onSelected: (_) {
                    setState(() {
                      _schoolCodeController.text = s.schoolCode;
                    });
                  },
                ),
              )
              .toList(growable: false),
        ),
      ],
    );
  }

  Widget _buildErrorBanner(String message, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline,
            color: colorScheme.onErrorContainer,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: colorScheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}
