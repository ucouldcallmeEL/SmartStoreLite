import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_spacing.dart';

enum AuthPage { signIn, register, resetPassword }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  AuthPage _page = AuthPage.signIn;
  String _selectedRole = 'Staff';

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gap = theme.extension<AppSpacing>()!.medium;
    final title = switch (_page) {
      AuthPage.signIn => 'Sign in',
      AuthPage.register => 'Create account',
      AuthPage.resetPassword => 'Reset password',
    };

    return Scaffold(
      appBar: AppBar(title: const Text('SmartStore Lite')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(gap),
            child: SizedBox(
              width: 360,
              child: Form(
                key: _formKey,
                child: Column(
                  key: ValueKey(_page),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(title, style: theme.textTheme.headlineMedium),
                    SizedBox(height: gap),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(labelText: 'Email'),
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        if (email.isEmpty) return 'Enter your email.';
                        final isValidEmail = RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(email);
                        return isValidEmail ? null : 'Enter a valid email address.';
                      },
                    ),
                    if (_page != AuthPage.resetPassword)
                      TextFormField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: InputDecoration(labelText: 'Password'),
                        validator: (value) {
                          final password = value ?? '';
                          if (password.isEmpty) return 'Enter your password.';
                          if (_page == AuthPage.register && password.length < 6) {
                            return 'Use at least 6 characters.';
                          }
                          return null;
                        },
                      ),
                    if (_page == AuthPage.register) ...[
                      SizedBox(height: gap),
                      DropdownMenu<String>(
                        label: const Text('Role'),
                        initialSelection: _selectedRole,
                        selectOnly: true,
                        expandedInsets: EdgeInsets.zero,
                        dropdownMenuEntries: const [
                          DropdownMenuEntry(value: 'Staff', label: 'Staff'),
                          DropdownMenuEntry(value: 'Manager', label: 'Manager'),
                        ],
                        onSelected: (role) {
                          if (role != null) {
                            setState(() => _selectedRole = role);
                          }
                        },
                      ),
                    ],
                    SizedBox(height: gap),
                    FilledButton(
                      onPressed: () async {
                        if (!_formKey.currentState!.validate()) return;
                        final page = _page;
                        final auth = FirebaseAuth.instance;
                        final email = _emailController.text.trim();
                        final password = _passwordController.text;

                        try {
                          switch (page) {
                            case AuthPage.signIn:
                              await auth.signInWithEmailAndPassword(
                                email: email,
                                password: password,
                              );
                              break;
                            case AuthPage.register:
                              final role = _selectedRole;
                              final credential = await auth
                                  .createUserWithEmailAndPassword(
                                    email: email,
                                    password: password,
                                  );
                              try {
                                await FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(credential.user!.uid)
                                    .set({'role': role});
                              } on FirebaseException {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Account created, but the role could not be saved.',
                                    ),
                                  ),
                                );
                              }
                              break;
                            case AuthPage.resetPassword:
                              await auth.sendPasswordResetEmail(email: email);
                              if (!context.mounted) return;

                              _passwordController.clear();
                              setState(() => _page = AuthPage.signIn);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('If an account exists, check your inbox for a reset link.'),
                                ),
                              );
                              return;
                          }

                          if (!context.mounted) return;
                          context.go('/dashboard');
                        } on FirebaseAuthException catch (error) {
                          if (!context.mounted) return;

                          final message = switch (page) {
                            AuthPage.signIn => 'Sign-in failed. Check your email and password.',
                            AuthPage.register => error.code == 'weak-password'
                                ? 'Choose a stronger password.'
                                : 'Could not create the account. Check your email and password.',
                            AuthPage.resetPassword => 'Could not request a reset. Check your email and try again.',
                          };

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(message)),
                          );
                        }
                      },
                      child: Text(title),
                    ),
                    if (_page == AuthPage.signIn) ...[
                      TextButton(
                        onPressed: () =>
                            setState(() => _page = AuthPage.register),
                        child: const Text('Create account'),
                      ),
                      TextButton(
                        onPressed: () =>
                            setState(() => _page = AuthPage.resetPassword),
                        child: const Text('Forgot password?'),
                      ),
                    ] else
                      TextButton(
                        onPressed: () => setState(() => _page = AuthPage.signIn),
                        child: const Text('Back to sign in'),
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
