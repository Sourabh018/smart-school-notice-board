import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'auth_provider.dart';
import 'parent_home.dart';
import 'teacher_home.dart';

// ════════════════════════════════════════════════════════════
//  PARENT REGISTRATION SCREEN
// ════════════════════════════════════════════════════════════

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _parentNameController = TextEditingController();
  final _phoneController      = TextEditingController();
  final _emailController      = TextEditingController();
  final _passwordController   = TextEditingController();

  // List of children — each map has name, class, division controllers
  final List<Map<String, dynamic>> _childForms = [
    {
      'nameCtrl': TextEditingController(),
      'class': '1',
      'division': 'A',
    }
  ];

  bool _obscurePassword = true;

  void _addChild() {
    setState(() {
      _childForms.add({
        'nameCtrl': TextEditingController(),
        'class': '1',
        'division': 'A',
      });
    });
  }

  void _removeChild(int i) {
    if (_childForms.length <= 1) return;
    setState(() {
      (_childForms[i]['nameCtrl'] as TextEditingController).dispose();
      _childForms.removeAt(i);
    });
  }

  final List<String> _classes = [
    '1','2','3','4','5','6',
    '7','8','9','10','11','12',
  ];
  final List<String> _divisions = ['A', 'B', 'C', 'D'];

  @override
  void dispose() {
    _parentNameController.dispose();
    for (final form in _childForms) {
      (form['nameCtrl'] as TextEditingController).dispose();
    }
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = Provider.of<AppAuthProvider>(context, listen: false);

    // Build children list from _childForms
    final children = _childForms.map((f) => {
      'childName': (f['nameCtrl'] as TextEditingController).text.trim(),
      'class':     f['class'] as String,
      'division':  f['division'] as String,
    }).toList();

    final success = await auth.registerParent(
      email:      _emailController.text,
      password:   _passwordController.text,
      parentName: _parentNameController.text,
      phone:      _phoneController.text,
      children:   children,
    );

    if (success && mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const ParentHomeScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AppAuthProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Parent Registration'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // ─── Header ───
                Center(
                  child: Column(
                    children: [
                      const CircleAvatar(
                        radius: 45,
                        backgroundColor: Colors.indigo,
                        child: Icon(
                          Icons.family_restroom,
                          size: 50,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Create Parent Account',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.indigo,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Stay updated with school notices',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                // ─── Parent Information ───
                _sectionHeader('Parent Information', Icons.person),
                const SizedBox(height: 10),

                _buildTextField(
                  controller: _parentNameController,
                  label: 'Parent Name',
                  hint: 'Enter parent full name',
                  icon: Icons.person_outline,
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Please enter parent name' : null,
                ),
                const SizedBox(height: 15),

                _buildTextField(
                  controller: _phoneController,
                  label: 'Phone Number',
                  hint: 'Enter 10-digit phone number',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Please enter phone number';
                    if (v.length != 10) return 'Enter valid 10-digit number';
                    return null;
                  },
                ),
                const SizedBox(height: 15),

                _buildTextField(
                  controller: _emailController,
                  label: 'Email Address',
                  hint: 'Enter email address',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Please enter email';
                    if (!v.contains('@')) return 'Enter valid email';
                    return null;
                  },
                ),
                const SizedBox(height: 15),

                // ─── Password ───
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: 'Minimum 6 characters',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () => setState(
                        () => _obscurePassword = !_obscurePassword,
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Please enter password';
                    if (v.length < 6) return 'Password must be 6+ characters';
                    return null;
                  },
                ),
                const SizedBox(height: 25),

                // ─── Child Information ───
                _sectionHeader('Child Information', Icons.child_care),
                const SizedBox(height: 10),

                for (int i = 0; i < _childForms.length; i++)
                  Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Child ${i + 1}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.indigo,
                              ),
                            ),
                            if (_childForms.length > 1)
                              IconButton(
                                onPressed: () => _removeChild(i),
                                icon: const Icon(Icons.remove_circle_outline,
                                    color: Colors.redAccent, size: 20),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                          ],
                        ),
                        const Divider(height: 20),
                        _buildTextField(
                          controller: _childForms[i]['nameCtrl'],
                          label: 'Child Name',
                          hint: 'Enter child full name',
                          icon: Icons.child_friendly_outlined,
                          validator: (v) => v == null || v.isEmpty
                              ? 'Please enter child name'
                              : null,
                        ),
                        const SizedBox(height: 15),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _childForms[i]['class'],
                                decoration: InputDecoration(
                                  labelText: 'Class',
                                  prefixIcon: const Icon(Icons.class_outlined),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  filled: true,
                                ),
                                items: _classes
                                    .map((c) => DropdownMenuItem(
                                          value: c,
                                          child: Text('Class $c'),
                                        ))
                                    .toList(),
                                onChanged: (v) => setState(
                                    () => _childForms[i]['class'] = v!),
                              ),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _childForms[i]['division'],
                                decoration: InputDecoration(
                                  labelText: 'Division',
                                  prefixIcon: const Icon(Icons.group_outlined),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  filled: true,
                                ),
                                items: _divisions
                                    .map((d) => DropdownMenuItem(
                                          value: d,
                                          child: Text('Div $d'),
                                        ))
                                    .toList(),
                                onChanged: (v) => setState(
                                    () => _childForms[i]['division'] = v!),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                Center(
                  child: OutlinedButton.icon(
                    onPressed: _addChild,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Another Child'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.indigo,
                      side: const BorderSide(color: Colors.indigo),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                // ─── Error Message ───
                if (auth.errorMessage.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            auth.errorMessage,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ),

                // ─── Register Button ───
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: auth.isLoading ? null : _register,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: auth.isLoading
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                          )
                        : const Text(
                            'Register',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 15),

                Center(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'Already have an account? Login',
                      style: TextStyle(
                        color: Colors.indigo,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.indigo, size: 22),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.indigo,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Divider(color: Colors.indigo.shade200, thickness: 1),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      validator: validator,
    );
  }
}

// ════════════════════════════════════════════════════════════
//  TEACHER REGISTRATION SCREEN
// ════════════════════════════════════════════════════════════

class TeacherRegisterScreen extends StatefulWidget {
  const TeacherRegisterScreen({super.key});

  @override
  State<TeacherRegisterScreen> createState() => _TeacherRegisterScreenState();
}

class _TeacherRegisterScreenState extends State<TeacherRegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _teacherNameController = TextEditingController();
  final _phoneController       = TextEditingController();
  final _emailController       = TextEditingController();
  final _passwordController    = TextEditingController();
  final _employeeIdController  = TextEditingController();

  // Dynamic class assignments
  final List<Map<String, dynamic>> _classForms = [
    {
      'subjectCtrl': TextEditingController(),
      'class': '1',
      'division': 'A',
    }
  ];

  bool _obscurePassword = true;

  void _addClassForm() {
    setState(() {
      _classForms.add({
        'subjectCtrl': TextEditingController(),
        'class': '1',
        'division': 'A',
      });
    });
  }

  void _removeClassForm(int i) {
    if (_classForms.length <= 1) return;
    setState(() {
      (_classForms[i]['subjectCtrl'] as TextEditingController).dispose();
      _classForms.removeAt(i);
    });
  }

  final List<String> _classes = [
    '1','2','3','4','5','6',
    '7','8','9','10','11','12',
  ];
  final List<String> _divisions = ['A', 'B', 'C', 'D'];

  @override
  void dispose() {
    _teacherNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _employeeIdController.dispose();
    for (final form in _classForms) {
      (form['subjectCtrl'] as TextEditingController).dispose();
    }
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = Provider.of<AppAuthProvider>(context, listen: false);

    final assignedClasses = _classForms.map((f) => {
      'class': f['class'] as String,
      'division': f['division'] as String,
      'subject': (f['subjectCtrl'] as TextEditingController).text.trim(),
    }).toList();

    final success = await auth.registerTeacherMultiClass(
      email:       _emailController.text,
      password:    _passwordController.text,
      teacherName: _teacherNameController.text,
      phone:       _phoneController.text,
      employeeId:  _employeeIdController.text,
      assignedClasses: assignedClasses,
    );

    if (success && mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const TeacherHomeScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AppAuthProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Teacher Registration'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Header ───
                Center(
                  child: Column(
                    children: [
                      const CircleAvatar(
                        radius: 45,
                        backgroundColor: Colors.indigo,
                        child: Icon(
                          Icons.school,
                          size: 50,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Create Teacher Account',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.indigo,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Manage class notices & updates',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                // ─── Teacher Information ───
                _sectionHeader('Teacher Information', Icons.person),
                const SizedBox(height: 10),

                _buildTextField(
                  controller: _teacherNameController,
                  label: 'Teacher Name',
                  hint: 'Enter full name',
                  icon: Icons.person_outline,
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Please enter teacher name' : null,
                ),
                const SizedBox(height: 15),

                _buildTextField(
                  controller: _employeeIdController,
                  label: 'Employee ID',
                  hint: 'Enter employee ID',
                  icon: Icons.badge_outlined,
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Please enter employee ID' : null,
                ),
                const SizedBox(height: 15),

                _buildTextField(
                  controller: _phoneController,
                  label: 'Phone Number',
                  hint: 'Enter 10-digit phone number',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Please enter phone number';
                    if (v.length != 10) return 'Enter valid 10-digit number';
                    return null;
                  },
                ),
                const SizedBox(height: 15),

                _buildTextField(
                  controller: _emailController,
                  label: 'Email Address',
                  hint: 'Enter email address',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Please enter email';
                    if (!v.contains('@')) return 'Enter valid email';
                    return null;
                  },
                ),
                const SizedBox(height: 15),

                // ─── Password ───
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: 'Minimum 6 characters',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () => setState(
                        () => _obscurePassword = !_obscurePassword,
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Please enter password';
                    if (v.length < 6) return 'Password must be 6+ characters';
                    return null;
                  },
                ),
                const SizedBox(height: 25),

                // ─── Class Assignments ───
                _sectionHeader('Class Assignments', Icons.class_),
                const SizedBox(height: 10),

                for (int i = 0; i < _classForms.length; i++)
                  Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Class Assignment ${i + 1}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.indigo,
                              ),
                            ),
                            if (_classForms.length > 1)
                              IconButton(
                                onPressed: () => _removeClassForm(i),
                                icon: const Icon(Icons.remove_circle_outline,
                                    color: Colors.redAccent, size: 20),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                          ],
                        ),
                        const Divider(height: 20),
                        _buildTextField(
                          controller: _classForms[i]['subjectCtrl'],
                          label: 'Subject',
                          hint: 'e.g. Mathematics, Science',
                          icon: Icons.menu_book_outlined,
                          validator: (v) => v == null || v.isEmpty
                              ? 'Please enter subject for class ${i + 1}'
                              : null,
                        ),
                        const SizedBox(height: 15),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _classForms[i]['class'],
                                decoration: InputDecoration(
                                  labelText: 'Class',
                                  prefixIcon: const Icon(Icons.class_outlined),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  filled: true,
                                ),
                                items: _classes
                                    .map((c) => DropdownMenuItem(
                                          value: c,
                                          child: Text('Class $c'),
                                        ))
                                    .toList(),
                                onChanged: (v) => setState(
                                    () => _classForms[i]['class'] = v!),
                              ),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _classForms[i]['division'],
                                decoration: InputDecoration(
                                  labelText: 'Division',
                                  prefixIcon: const Icon(Icons.group_outlined),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  filled: true,
                                ),
                                items: _divisions
                                    .map((d) => DropdownMenuItem(
                                          value: d,
                                          child: Text('Div $d'),
                                        ))
                                    .toList(),
                                onChanged: (v) => setState(
                                    () => _classForms[i]['division'] = v!),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                Center(
                  child: OutlinedButton.icon(
                    onPressed: _addClassForm,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Another Class'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.indigo,
                      side: const BorderSide(color: Colors.indigo),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                // ─── Error Message ───
                if (auth.errorMessage.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            auth.errorMessage,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ),

                // ─── Register Button ───
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: auth.isLoading ? null : _register,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: auth.isLoading
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                          )
                        : const Text(
                            'Register as Teacher',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 15),

                Center(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'Already have an account? Login',
                      style: TextStyle(
                        color: Colors.indigo,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.indigo, size: 22),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.indigo,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Divider(color: Colors.indigo.shade200, thickness: 1),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      validator: validator,
    );
  }
}

// ════════════════════════════════════════════════════════════
//  STUDENT REGISTRATION SCREEN
// ════════════════════════════════════════════════════════════

class StudentRegisterScreen extends StatefulWidget {
  const StudentRegisterScreen({super.key});

  @override
  State<StudentRegisterScreen> createState() => _StudentRegisterScreenState();
}

class _StudentRegisterScreenState extends State<StudentRegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _studentNameController = TextEditingController();
  final _rollNoController      = TextEditingController();
  final _emailController       = TextEditingController();
  final _passwordController    = TextEditingController();

  String _selectedClass    = '1';
  String _selectedDivision = 'A';
  bool _obscurePassword    = true;

  final List<String> _classes = [
    '1','2','3','4','5','6',
    '7','8','9','10','11','12',
  ];
  final List<String> _divisions = ['A', 'B', 'C', 'D'];

  @override
  void dispose() {
    _studentNameController.dispose();
    _rollNoController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = Provider.of<AppAuthProvider>(context, listen: false);

    final success = await auth.registerStudent(
      email:       _emailController.text,
      password:    _passwordController.text,
      studentName: _studentNameController.text,
      className:   _selectedClass,
      division:    _selectedDivision,
      rollNo:      _rollNoController.text,
    );

    if (success && mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const ParentHomeScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AppAuthProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Registration'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Column(
                    children: [
                      const CircleAvatar(
                        radius: 45,
                        backgroundColor: Colors.deepOrange,
                        child: Icon(
                          Icons.person,
                          size: 50,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Create Student Account',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.deepOrange,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Get access to class notices & timetable',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                _sectionHeader('Student Information', Icons.person, Colors.deepOrange),
                const SizedBox(height: 10),

                _buildTextField(
                  controller: _studentNameController,
                  label: 'Student Name',
                  hint: 'Enter full name',
                  icon: Icons.person_outline,
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Please enter student name' : null,
                ),
                const SizedBox(height: 15),

                _buildTextField(
                  controller: _rollNoController,
                  label: 'Roll Number',
                  hint: 'Enter your roll number',
                  icon: Icons.numbers_outlined,
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Please enter roll number' : null,
                ),
                const SizedBox(height: 15),

                _buildTextField(
                  controller: _emailController,
                  label: 'Email Address',
                  hint: 'Enter email address',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Please enter email';
                    if (!v.contains('@')) return 'Enter valid email';
                    return null;
                  },
                ),
                const SizedBox(height: 15),

                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: 'Minimum 6 characters',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () => setState(
                        () => _obscurePassword = !_obscurePassword,
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Please enter password';
                    if (v.length < 6) return 'Password must be 6+ characters';
                    return null;
                  },
                ),
                const SizedBox(height: 25),

                _sectionHeader('Class Information', Icons.class_, Colors.deepOrange),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedClass,
                        decoration: InputDecoration(
                          labelText: 'Class',
                          prefixIcon: const Icon(Icons.class_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                        ),
                        items: _classes
                            .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text('Class $c'),
                                ))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _selectedClass = v!),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedDivision,
                        decoration: InputDecoration(
                          labelText: 'Division',
                          prefixIcon: const Icon(Icons.group_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                        ),
                        items: _divisions
                            .map((d) => DropdownMenuItem(
                                  value: d,
                                  child: Text('Div $d'),
                                ))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _selectedDivision = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),

                if (auth.errorMessage.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            auth.errorMessage,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: auth.isLoading ? null : _register,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepOrange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: auth.isLoading
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                          )
                        : const Text(
                            'Register as Student',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 15),

                Center(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'Already have an account? Login',
                      style: TextStyle(
                        color: Colors.deepOrange,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Divider(color: color.withOpacity(0.3), thickness: 1),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
      ),
      validator: validator,
    );
  }
}