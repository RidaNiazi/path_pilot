import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_theme.dart';
import 'main_nav_screen.dart';

class AuthProfileScreen extends StatefulWidget {
  final bool startAtProfileSetup;
  const AuthProfileScreen({super.key, this.startAtProfileSetup = false});

  @override
  State<AuthProfileScreen> createState() => _AuthProfileScreenState();
}

class _AuthProfileScreenState extends State<AuthProfileScreen> {
  bool _isLogin = true;
  bool _showProfileStep = false;
  bool _isLoading = false;

  // Auth Controllers
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Profile Setup Controllers
  final _nameController = TextEditingController();
  final _degreeController = TextEditingController();
  String _selectedGoal = 'Flutter Developer Internship';

  final List<String> _goalOptions = [
    'Flutter Developer Internship',
    'Frontend Web Internship',
    'Backend & Cloud Internship',
    'Data Science / AI Internship',
    'Graduate Software Engineer',
  ];

  final List<String> _availableSkills = [
    'Dart',
    'Flutter',
    'Firebase',
    'Git & GitHub',
    'REST APIs',
    'Python',
    'SQL',
    'UI/UX Design',
  ];
  final Set<String> _selectedSkills = {'Dart', 'Flutter'};

  @override
  void initState() {
    super.initState();
    _showProfileStep = widget.startAtProfileSetup;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _degreeController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  Future<void> _submitAuth() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.length < 6) {
      _showError('Enter a valid email and a password (min 6 characters).');
      return;
    }

    setState(() => _isLoading = true);
    try {
      if (_isLogin) {
        final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        // Check if profile already exists in Firestore
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(cred.user!.uid)
            .get();

        if (!mounted) return;
        if (doc.exists) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const MainNavScreen()),
          );
        } else {
          setState(() => _showProfileStep = true);
        }
      } else {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        if (!mounted) return;
        setState(() => _showProfileStep = true);
      }
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? 'Authentication failed.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      _showError('Please enter your registered email address first.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      // 1. Send Firebase Auth password reset link to the user's email
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

      // 2. Check Firestore database for this email and log the reset timestamp
      final userQuery = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (userQuery.docs.isNotEmpty) {
        await userQuery.docs.first.reference.update({
          'lastPasswordResetAt': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Password reset link sent to $email. Check your inbox!'),
          backgroundColor: AppTheme.secondaryTeal,
        ),
      );
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? 'Could not send password reset email.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
  Future<void> _saveProfileAndContinue() async {
    final name = _nameController.text.trim();
    final degree = _degreeController.text.trim();

    if (name.isEmpty || degree.isEmpty) {
      _showError('Please enter your full name and degree program.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': user.email,
        'name': name,
        'degree': degree,
        'selectedGoal': _selectedGoal,
        'currentSkills': _selectedSkills.toList(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainNavScreen()),
      );
    } catch (e) {
      _showError('Failed to save profile: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: _showProfileStep ? _buildProfileForm() : _buildAuthForm(),
          ),
        ),
      ),
    );
  }

  Widget _buildAuthForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.explore_rounded, size: 64, color: AppTheme.primaryIndigo),
        const SizedBox(height: 16),
        Text(
          _isLogin ? 'Welcome Back to PathPilot' : 'Create Your PathPilot Account',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppTheme.textDark,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _isLogin
              ? 'Sign in to track your career roadmap and applications.'
              : 'Start organizing your internships, skills, and documents.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppTheme.textMuted),
        ),
        const SizedBox(height: 32),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'University or Personal Email',
            prefixIcon: Icon(Icons.email_outlined),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _passwordController,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Password (6+ characters)',
            prefixIcon: Icon(Icons.lock_outline),
            border: OutlineInputBorder(),
          ),
        ),
        if (_isLogin)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _isLoading ? null : _resetPassword,
              child: const Text('Forgot Password?'),
            ),
          )
        else
          const SizedBox(height: 24),
        FilledButton(
          onPressed: _isLoading ? null : _submitAuth,
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.primaryIndigo,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: _isLoading
              ? const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
          )
              : Text(_isLogin ? 'Sign In' : 'Create Account'),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => setState(() => _isLogin = !_isLogin),
          child: Text(
            _isLogin
                ? "Don't have an account? Sign Up"
                : 'Already have an account? Sign In',
          ),
        ),
      ],
    );
  }

  Widget _buildProfileForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Set Up Your Student Profile',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppTheme.textDark,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'PathPilot uses this to tailor your skill roadmap and document checklist.',
          style: TextStyle(color: AppTheme.textMuted),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'Full Name (e.g., Rida Fatima)',
            prefixIcon: Icon(Icons.person_outline),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _degreeController,
          decoration: const InputDecoration(
            labelText: 'Degree & Semester (e.g., BSCS - 5th Sem)',
            prefixIcon: Icon(Icons.school_outlined),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: _selectedGoal,
          decoration: const InputDecoration(
            labelText: 'Primary Career Goal',
            prefixIcon: Icon(Icons.flag_outlined),
            border: OutlineInputBorder(),
          ),
          items: _goalOptions
              .map((goal) => DropdownMenuItem(value: goal, child: Text(goal)))
              .toList(),
          onChanged: (val) {
            if (val != null) setState(() => _selectedGoal = val);
          },
        ),
        const SizedBox(height: 20),
        const Text(
          'Select Your Current Skills:',
          style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textDark),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: _availableSkills.map((skill) {
            final isSelected = _selectedSkills.contains(skill);
            return FilterChip(
              label: Text(skill),
              selected: isSelected,
              selectedColor: AppTheme.primaryIndigo.withOpacity(0.18),
              checkmarkColor: AppTheme.primaryIndigo,
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    _selectedSkills.add(skill);
                  } else {
                    _selectedSkills.remove(skill);
                  }
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 28),
        FilledButton(
          onPressed: _isLoading ? null : _saveProfileAndContinue,
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.secondaryTeal,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: _isLoading
              ? const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
          )
              : const Text('Save Profile & Launch Dashboard'),
        ),
      ],
    );
  }
}