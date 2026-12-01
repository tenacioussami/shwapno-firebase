import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../widgets/common.dart';
import '../../widgets/app_shell.dart';
import '../admin/admin_screen.dart';
import 'reset_screen.dart';

class AuthScreen extends StatefulWidget {
  final bool register;
  const AuthScreen({super.key, this.register = false});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      identity = TextEditingController(),
      phone = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController();
  bool remember = true, visible = false;
  String? error;
  @override
  void dispose() {
    for (final c in [name, identity, phone, password, confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  void home() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => context.read<AuthProvider>().user!.isAdmin
            ? const AdminScreen()
            : const AppShell(),
      ),
      (_) => false,
    );
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() => error = null);
    try {
      await context.read<AuthProvider>().authenticate(
        widget.register
            ? {
                'name': name.text.trim(),
                'email': identity.text.trim(),
                'phone': phone.text.trim(),
                'password': password.text,
              }
            : {'identity': identity.text.trim(), 'password': password.text},
        register: widget.register,
        remember: remember,
      );
      if (mounted) {
        await context.read<CatalogProvider>().load();
      }
      if (mounted) home();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().busy;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Brand(),
                    const SizedBox(height: 32),
                    Container(
                      height: 145,
                      decoration: BoxDecoration(
                        color: AppColors.lightGreen,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: 20),
                          const Expanded(
                            child: Text(
                              'A fresh start\nto your day.',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: AppColors.green,
                              ),
                            ),
                          ),
                          ClipRRect(
                            borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(28),
                            ),
                            child: Image.asset(
                              'assets/products/orange.jpg',
                              width: 135,
                              height: 145,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      widget.register ? 'Create your account' : 'Welcome back!',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.register
                          ? 'Good food. Great choices. All in one place.'
                          : 'Your fresh favourites are just a sign in away.',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 24),
                    if (widget.register) ...[
                      TextFormField(
                        controller: name,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Full name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) => v!.trim().length < 2
                            ? 'Enter your full name'
                            : null,
                      ),
                      const SizedBox(height: 16),
                    ],
                    TextFormField(
                      controller: identity,
                      keyboardType: widget.register
                          ? TextInputType.emailAddress
                          : TextInputType.text,
                      autofillHints: const [AutofillHints.username],
                      decoration: InputDecoration(
                        labelText: widget.register
                            ? 'Email address'
                            : 'Email address',
                        prefixIcon: const Icon(Icons.alternate_email),
                      ),
                      validator: (v) =>
                          v!.trim().isEmpty ||
                              (widget.register &&
                                  !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                      .hasMatch(v.trim()))
                          ? 'Enter a valid ${widget.register ? 'email' : 'email address'}'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    if (widget.register) ...[
                      TextFormField(
                        controller: phone,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone number',
                          hintText: '01XXXXXXXXX',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        validator: (v) =>
                            !RegExp(r'^(\+88)?01[3-9]\d{8}$')
                                .hasMatch(v!.trim())
                            ? 'Enter a Bangladesh mobile number'
                            : null,
                      ),
                      const SizedBox(height: 16),
                    ],
                    TextFormField(
                      controller: password,
                      obscureText: !visible,
                      autofillHints: [
                        widget.register
                            ? AutofillHints.newPassword
                            : AutofillHints.password,
                      ],
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: visible ? 'Hide password' : 'Show password',
                          onPressed: () => setState(() => visible = !visible),
                          icon: Icon(
                            visible
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                      validator: (v) => v!.length < (widget.register ? 8 : 1)
                          ? 'Use at least ${widget.register ? 8 : 1} characters'
                          : null,
                    ),
                    if (widget.register) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: confirm,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Confirm password',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        validator: (v) => v != password.text
                            ? 'Passwords do not match'
                            : null,
                      ),
                    ],
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Checkbox(
                              value: remember,
                              onChanged: busy
                                  ? null
                                  : (v) => setState(() => remember = v!),
                            ),
                            const Text('Remember me'),
                          ],
                        ),
                        if (!widget.register)
                          TextButton(
                            onPressed: () => open(context, const ResetScreen()),
                            child: const Text('Forgot password?'),
                          ),
                      ],
                    ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: busy ? null : submit,
                        child: busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                widget.register ? 'Create account' : 'Sign in',
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton(
                        onPressed: busy
                            ? null
                            : () => open(
                                context,
                                AuthScreen(register: !widget.register),
                              ),
                        child: Text(
                          widget.register
                              ? 'Already a member? Sign in'
                              : 'New here? Create an account',
                        ),
                      ),
                    ),
                    if (Config.demo)
                      const Notice(
                        'Sign in using your registered account. Your store connection is required to continue.',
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
