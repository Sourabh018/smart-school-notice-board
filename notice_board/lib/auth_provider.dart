import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';
import 'notification_service.dart';

class AppAuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? _user;
  String _role = '';
  bool _isLoading = false;
  String _errorMessage = '';
  bool _initialized = false;
  String _approvalStatus = ''; // 'pending' | 'approved' | 'rejected' | ''
  StreamSubscription? _approvalListener;

  // ─── Parent Fields ───
  String _parentName = '';
  String _childName = '';
  String _childClass = '';
  String _childDivision = '';
  String _phone = '';
  List<Map<String, String>> _children = [];
  int _selectedChildIndex = 0;

  // ─── Student Fields ───
  String _studentName = '';
  String _studentClass = '';
  String _studentDivision = '';
  String _studentRollNo = '';

  // ─── Teacher Fields ───
  String _teacherName = '';
  String _teacherEmail = '';
  String _teacherPhone = '';
  String _teacherSubject = '';
  String _teacherEmployeeId = '';
  List<Map<String, String>> _assignedClasses = [];
  // e.g. [{'class': '5', 'division': 'A'}, {'class': '6', 'division': 'B'}]

  // ─── Common Getters ───
  User? get user => _user;
  String get role => _role;
  String get approvalStatus => _approvalStatus;
  bool get isPending => _approvalStatus == 'pending';
  bool get isRejected => _approvalStatus == 'rejected';
  String? get displayName {
  if (_role == 'teacher') return _teacherName;
  if (_role == 'parent') return _parentName;
  if (_role == 'student') return _studentName;
  if (_role == 'admin') return _user?.email ?? 'Admin';
  return _user?.displayName;
}
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;
  bool get isLoggedIn => _user != null;
  bool get initialized => _initialized;

  // ─── Role Check Getters ───
  bool get isAdmin => _role == 'admin';
  bool get isTeacher => _role == 'teacher';
  bool get isParent => _role == 'parent';
  bool get isStudent => _role == 'student';

  // ─── Parent Getters ───
  String get parentName => _parentName;
  String get childName => _childName;
  String get childClass => _childClass;
  String get childDivision => _childDivision;
  String get phone => _phone;
  List<Map<String, String>> get children => _children;
  int get selectedChildIndex => _selectedChildIndex;
  Map<String, String> get selectedChild =>
      _children.isNotEmpty ? _children[_selectedChildIndex] : {};
  bool get hasMultipleChildren => _children.length > 1;

  // ─── Student Getters ───
  String get studentName => _studentName;
  String get studentClass => _studentClass;
  String get studentDivision => _studentDivision;
  String get studentRollNo => _studentRollNo;

  // ─── Teacher Getters ───
  String get teacherName => _teacherName;
  String get teacherEmail => _teacherEmail;
  String get teacherPhone => _teacherPhone;
  String get teacherSubject => _teacherSubject;
  String get teacherEmployeeId => _teacherEmployeeId;
  List<Map<String, String>> get assignedClasses => _assignedClasses;
  bool get hasMultipleClasses => _assignedClasses.length > 1;

  String get primaryClass => _assignedClasses.isNotEmpty ? (_assignedClasses[0]['class'] ?? '') : '';
  String get primaryDivision => _assignedClasses.isNotEmpty ? (_assignedClasses[0]['division'] ?? '') : '';

  AppAuthProvider() {
    _init();
  }

  // ════════════════════════════════════════════
  //              INITIALIZATION
  // ════════════════════════════════════════════

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _role = prefs.getString('role') ?? '';
    _approvalStatus = prefs.getString('approvalStatus') ?? '';

    // ─── Load cached parent data ───
    _parentName    = prefs.getString('parentName')    ?? '';
    _childName     = prefs.getString('childName')     ?? '';
    _childClass    = prefs.getString('childClass')    ?? '';
    _childDivision = prefs.getString('childDivision') ?? '';
    _phone         = prefs.getString('phone')         ?? '';

    final childrenJson = prefs.getString('children');
    if (childrenJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(childrenJson);
        _children = decoded
            .map((e) => Map<String, String>.from(e))
            .toList();
      } catch (_) {
        _children = [];
      }
    }
    _selectedChildIndex = prefs.getInt('selectedChildIndex') ?? 0;
    if (_selectedChildIndex >= _children.length) _selectedChildIndex = 0;

    // ─── Load cached student data ───
    _studentName     = prefs.getString('studentName')     ?? '';
    _studentClass    = prefs.getString('studentClass')    ?? '';
    _studentDivision = prefs.getString('studentDivision') ?? '';
    _studentRollNo   = prefs.getString('studentRollNo')   ?? '';

    // ─── Load cached teacher data ───
    _teacherName       = prefs.getString('teacherName')       ?? '';
    _teacherEmail      = prefs.getString('teacherEmail')      ?? '';
    _teacherPhone      = prefs.getString('teacherPhone')      ?? '';
    _teacherSubject    = prefs.getString('teacherSubject')    ?? '';
    _teacherEmployeeId = prefs.getString('teacherEmployeeId') ?? '';

    final classesJson = prefs.getString('assignedClasses');
    if (classesJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(classesJson);
        _assignedClasses = decoded
            .map((e) => Map<String, String>.from(e))
            .toList();
      } catch (_) {
        _assignedClasses = [];
      }
    }

    // ─── Early init if cached role + Firebase already has a current user ───
    if (_role.isNotEmpty) {
      _user = _auth.currentUser;
      if (_user != null) {
        _initialized = true;
        notifyListeners();
      }
    }

    // ─── Listen to auth state ───
    _auth.authStateChanges().listen((User? user) async {
      _user = user;
      if (user != null) {
        await _loadUserData(user.uid);
      } else {
        await _clearLocalData();
      }
      _initialized = true;
      notifyListeners();
    });
  }

  // ════════════════════════════════════════════
  //              LOAD USER DATA
  // ════════════════════════════════════════════

  Future<void> _loadUserData(String uid) async {
    try {
      // ─── Check 'users' collection first ───
      final userDoc = await _firestore.collection('users').doc(uid).get();

      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        final role = data['role'] ?? '';

        if (role == 'admin') {
          await _setAdminRole();
          return;
        }

        if (role == 'teacher') {
          await _loadTeacherData(data, uid);
          return;
        }

        if (role == 'student') {
          await _loadStudentData(data, uid);
          return;
        }

        if (role == 'parent') {
          await _loadParentData(data, uid);
          return;
        }
      }

      // ─── Check 'admins' collection ───
      final adminDoc = await _firestore.collection('admins').doc(uid).get();
      if (adminDoc.exists) {
        await _setAdminRole();
        return;
      }

      // ─── Check 'students' collection ───
      final studentDoc = await _firestore.collection('students').doc(uid).get();
      if (studentDoc.exists) {
        final data = studentDoc.data() as Map<String, dynamic>;
        await _loadStudentData(data, uid);
        return;
      }

      // ─── Check 'teachers' collection ───
      final teacherDoc =
          await _firestore.collection('teachers').doc(uid).get();
      if (teacherDoc.exists) {
        final data = teacherDoc.data() as Map<String, dynamic>;
        await _loadTeacherData(data, uid);
        return;
      }

      // ─── Check 'parents' collection ───
      final parentDoc = await _firestore.collection('parents').doc(uid).get();
      if (parentDoc.exists) {
        final data = parentDoc.data() as Map<String, dynamic>;
        await _loadParentData(data, uid);
        return;
      }

      _role = '';
      notifyListeners();
    } catch (e) {
      debugPrint('Firestore error: $e');
      notifyListeners();
    }
  }

  // ════════════════════════════════════════════
  //              STUDENT METHODS
  // ════════════════════════════════════════════

  Future<void> _loadStudentData(
      Map<String, dynamic> data, String uid) async {
    _role            = 'student';
    _studentName     = data['studentName'] ?? data['name'] ?? '';
    _studentClass    = data['className'] ?? '';
    _studentDivision = data['division'] ?? '';
    _studentRollNo   = data['rollNo'] ?? '';

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('role',            _role);
    await prefs.setString('studentName',     _studentName);
    await prefs.setString('studentClass',    _studentClass);
    await prefs.setString('studentDivision', _studentDivision);
    await prefs.setString('studentRollNo',   _studentRollNo);

    notifyListeners();
  }

  Future<bool> registerStudent({
    required String email,
    required String password,
    required String studentName,
    required String className,
    required String division,
    required String rollNo,
  }) async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final uid = result.user!.uid;

      final studentData = {
        'studentName': studentName.trim(),
        'name':        studentName.trim(),
        'className':   className.trim(),
        'division':    division.trim(),
        'rollNo':      rollNo.trim(),
        'email':       email.trim(),
        'role':        'student',
        'createdAt':   FieldValue.serverTimestamp(),
      };

      await _firestore.collection('users').doc(uid).set(studentData);
      await _firestore.collection('students').doc(uid).set(studentData);

      await _loadUserData(uid);
      await NotificationService.saveTokenToUser(uid);

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _errorMessage = _getRegisterErrorMessage(e.code);
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Registration failed. Try again.';
      notifyListeners();
      return false;
    }
  }

  // ════════════════════════════════════════════
  //              ADMIN METHODS
  // ════════════════════════════════════════════

  Future<void> _setAdminRole() async {
    _role = 'admin';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('role', _role);
    notifyListeners();
  }

  // ════════════════════════════════════════════
  //              TEACHER METHODS
  // ════════════════════════════════════════════

  Future<void> _loadTeacherData(
      Map<String, dynamic> data, String uid) async {
    _role              = 'teacher';
    _teacherName       = data['teacherName']   ?? data['name']  ?? '';
    _teacherEmail      = data['email']         ?? '';
    _teacherPhone      = data['phone']         ?? '';
    _teacherSubject    = data['subject']       ?? '';
    _teacherEmployeeId = data['employeeId']    ?? '';
    _approvalStatus    = data['status']        ?? 'approved';

    // ─── Load assigned classes ───
    if (data['assignedClasses'] != null && data['assignedClasses'] is List) {
      _assignedClasses =
          (data['assignedClasses'] as List).map((cls) {
        return Map<String, String>.from({
          'class':    cls['class']?.toString()    ?? '',
          'division': cls['division']?.toString() ?? '',
          'subject':  cls['subject']?.toString()  ?? '',
        });
      }).toList();
    } else {
      // ─── Backward compatible single-class format ───
      _assignedClasses = [
        {
          'class':    data['class']?.toString()    ?? '',
          'division': data['division']?.toString() ?? '',
          'subject':  data['subject']?.toString()  ?? '',
        }
      ];
    }

    // ─── Cache teacher data ───
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('role',              _role);
    await prefs.setString('approvalStatus',    _approvalStatus);
    await prefs.setString('teacherName',       _teacherName);
    await prefs.setString('teacherEmail',      _teacherEmail);
    await prefs.setString('teacherPhone',      _teacherPhone);
    await prefs.setString('teacherSubject',    _teacherSubject);
    await prefs.setString('teacherEmployeeId', _teacherEmployeeId);
    await prefs.setString('assignedClasses',   jsonEncode(_assignedClasses));

    notifyListeners();

    if (_approvalStatus == 'pending') _listenToApprovalStatus(uid);
  }

  /// Register a new teacher account
  Future<bool> registerTeacher({
    required String email,
    required String password,
    required String teacherName,
    required String phone,
    required String subject,
    required String employeeId,
    required String className,
    required String division,
  }) async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final uid = result.user!.uid;

      final teacherData = {
        'teacherName': teacherName.trim(),
        'name':        teacherName.trim(),
        'phone':       phone.trim(),
        'email':       email.trim(),
        'subject':     subject.trim(),
        'employeeId':  employeeId.trim(),
        'role':        'teacher',
        'status':      'pending',
        'assignedClasses': [
          {
            'class':    className.trim(),
            'division': division.trim(),
            'subject':  subject.trim(),
          }
        ],
        // ─── Backward compatible single-class fields ───
        'class':    className.trim(),
        'division': division.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      };

      // ─── Save to both collections for compatibility ───
      await _firestore.collection('users').doc(uid).set(teacherData);
      await _firestore.collection('teachers').doc(uid).set(teacherData);

      final requestData = {
        'uid': uid,
        'email': email.trim(),
        'name': teacherName.trim(),
        'role': 'teacher',
        'status': 'pending',
        'assignedClasses': [
          {
            'class':    className.trim(),
            'division': division.trim(),
            'subject':  subject.trim(),
          }
        ],
        'createdAt': FieldValue.serverTimestamp(),
      };
      await _firestore.collection('registrationRequests').doc(uid).set(requestData);

      await _loadUserData(uid);
      await NotificationService.saveTokenToUser(uid);

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _errorMessage = _getRegisterErrorMessage(e.code);
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Registration failed. Try again.';
      notifyListeners();
      return false;
    }
  }

  /// Register a new teacher account with multiple class assignments
  Future<bool> registerTeacherMultiClass({
    required String email,
    required String password,
    required String teacherName,
    required String phone,
    required String employeeId,
    required List<Map<String, String>> assignedClasses,
  }) async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final uid = result.user!.uid;

      final teacherData = {
        'teacherName': teacherName.trim(),
        'name':        teacherName.trim(),
        'phone':       phone.trim(),
        'email':       email.trim(),
        'employeeId':  employeeId.trim(),
        'role':        'teacher',
        'status':      'pending',
        'assignedClasses': assignedClasses,
        // backward compat — first class as top-level fields
        'class':    assignedClasses[0]['class']?.trim(),
        'division': assignedClasses[0]['division']?.trim(),
        'subject':  assignedClasses[0]['subject']?.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      };

      await _firestore.collection('users').doc(uid).set(teacherData);
      await _firestore.collection('teachers').doc(uid).set(teacherData);

      final requestData = {
        'uid': uid,
        'email': email.trim(),
        'name': teacherName.trim(),
        'role': 'teacher',
        'status': 'pending',
        'assignedClasses': assignedClasses,
        'createdAt': FieldValue.serverTimestamp(),
      };
      await _firestore.collection('registrationRequests').doc(uid).set(requestData);

      await _loadUserData(uid);
      await NotificationService.saveTokenToUser(uid);

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _errorMessage = _getRegisterErrorMessage(e.code);
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Registration failed. Try again.';
      notifyListeners();
      return false;
    }
  }

  /// Add a new class to teacher's assigned classes
  Future<bool> addAssignedClass({
    required String className,
    required String division,
    required String subject,
  }) async {
    if (_user == null || _role != 'teacher') return false;

    _isLoading = true;
    notifyListeners();

    try {
      final newClass = {
        'class':    className.trim(),
        'division': division.trim(),
        'subject':  subject.trim(),
      };

      await _firestore.collection('users').doc(_user!.uid).update({
        'assignedClasses': FieldValue.arrayUnion([newClass]),
      });
      await _firestore.collection('teachers').doc(_user!.uid).update({
        'assignedClasses': FieldValue.arrayUnion([newClass]),
      });

      _assignedClasses.add(Map<String, String>.from(newClass));

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('assignedClasses', jsonEncode(_assignedClasses));

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to add class. Try again.';
      debugPrint('Add class error: $e');
      notifyListeners();
      return false;
    }
  }

  /// Remove a class from teacher's assigned classes
  Future<bool> removeAssignedClass(int index) async {
    if (_user == null || _role != 'teacher') return false;
    if (_assignedClasses.length <= 1) {
      _errorMessage = 'You must have at least one class assigned.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    notifyListeners();

    try {
      _assignedClasses.removeAt(index);

      await _firestore.collection('users').doc(_user!.uid).update({
        'assignedClasses': _assignedClasses
            .map((c) => {
                  'class':    c['class'],
                  'division': c['division'],
                  'subject':  c['subject'],
                })
            .toList(),
      });
      await _firestore.collection('teachers').doc(_user!.uid).update({
        'assignedClasses': _assignedClasses
            .map((c) => {
                  'class':    c['class'],
                  'division': c['division'],
                  'subject':  c['subject'],
                })
            .toList(),
      });

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('assignedClasses', jsonEncode(_assignedClasses));

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to remove class. Try again.';
      notifyListeners();
      return false;
    }
  }

  /// Refresh teacher data from Firestore
  Future<void> refreshTeacherData() async {
    if (_user != null && _role == 'teacher') {
      await _loadUserData(_user!.uid);
    }
  }

  // ════════════════════════════════════════════
  //              PARENT METHODS
  // ════════════════════════════════════════════

  Future<void> _loadParentData(
      Map<String, dynamic> data, String uid) async {
    _role       = 'parent';
    _parentName = data['parentName'] ?? data['name'] ?? '';
    _phone      = data['phone']      ?? '';
    _approvalStatus = data['status'] ?? 'approved'; // default approved for old accounts

    if (data['children'] != null && data['children'] is List) {
      _children = (data['children'] as List).map((child) {
        return Map<String, String>.from({
          'childName': child['childName']?.toString() ?? '',
          'class':     child['class']?.toString()     ?? '',
          'division':  child['division']?.toString()  ?? '',
          'studentId': child['studentId']?.toString() ?? '',
        });
      }).toList();
    } else {
      _children = [
        {
          'childName': data['childName']?.toString() ?? '',
          'class':     data['class']?.toString()     ?? '',
          'division':  data['division']?.toString()  ?? '',
          'studentId': data['studentId']?.toString() ?? '',
        }
      ];
    }

    if (_selectedChildIndex >= _children.length) _selectedChildIndex = 0;
    _updateSelectedChildFields();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('role',            _role);
    await prefs.setString('approvalStatus',  _approvalStatus);
    await prefs.setString('parentName',      _parentName);
    await prefs.setString('childName',       _childName);
    await prefs.setString('childClass',      _childClass);
    await prefs.setString('childDivision',   _childDivision);
    await prefs.setString('phone',           _phone);
    await prefs.setString('children',        jsonEncode(_children));
    await prefs.setInt('selectedChildIndex', _selectedChildIndex);

    NotificationService.listenForNewNotices(_childClass, uid);

    notifyListeners();

    if (_approvalStatus == 'pending') _listenToApprovalStatus(uid);
  }

  void _updateSelectedChildFields() {
    if (_children.isNotEmpty) {
      final child    = _children[_selectedChildIndex];
      _childName     = child['childName'] ?? '';
      _childClass    = child['class']     ?? '';
      _childDivision = child['division']  ?? '';
    }
  }

  Future<void> switchChild(int index) async {
    if (index >= 0 && index < _children.length) {
      _selectedChildIndex = index;
      _updateSelectedChildFields();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('selectedChildIndex', _selectedChildIndex);
      await prefs.setString('childName',     _childName);
      await prefs.setString('childClass',    _childClass);
      await prefs.setString('childDivision', _childDivision);

      notifyListeners();
    }
  }

  Future<bool> registerParent({
    required String email,
    required String password,
    required String parentName,
    required String phone,
    required List<Map<String, String>> children,
  }) async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final uid = result.user!.uid;

      final parentData = {
        'parentName': parentName.trim(),
        'phone':      phone.trim(),
        'email':      email.trim(),
        'role':       'parent',
        'status':     'pending',
        'children': children.map((c) => {
          'childName': c['childName']?.trim(),
          'class':     c['class']?.trim(),
          'division':  c['division']?.trim(),
        }).toList(),
        // backward compat — first child as top-level fields
        'childName': children[0]['childName']?.trim(),
        'class':     children[0]['class']?.trim(),
        'division':  children[0]['division']?.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      };

      await _firestore.collection('users').doc(uid).set(parentData);
      await _firestore.collection('parents').doc(uid).set(parentData);

      final requestData = {
        'uid': uid,
        'email': email.trim(),
        'name': parentName.trim(),
        'role': 'parent',
        'status': 'pending',
        'targetClass': children.isNotEmpty ? children[0]['class']?.trim() : null,
        'targetDivision': children.isNotEmpty ? children[0]['division']?.trim() : null,
        'children': children.map((c) => {
          'childName': c['childName']?.trim(),
          'class':     c['class']?.trim(),
          'division':  c['division']?.trim(),
        }).toList(),
        'phone': phone.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      };
      await _firestore.collection('registrationRequests').doc(uid).set(requestData);

      for (final child in children) {
        final studentDoc = _firestore.collection('students').doc();
        await studentDoc.set({
          'studentName': child['childName']?.trim() ?? '',
          'name':        child['childName']?.trim() ?? '',
          'className':   child['class']?.trim() ?? '',
          'division':    child['division']?.trim() ?? '',
          'parentUid':   uid,
          'parentName':  parentName.trim(),
          'parentPhone': phone.trim(),
          'role':        'student',
          'rollNo':      '',
          'createdAt':   FieldValue.serverTimestamp(),
        });
      }

      await _loadUserData(uid);
      await NotificationService.saveTokenToUser(uid);

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _errorMessage = _getRegisterErrorMessage(e.code);
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Registration failed. Try again.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> addChild({
    required String childName,
    required String childClass,
    required String childDivision,
  }) async {
    if (_user == null || _role != 'parent') return false;

    _isLoading = true;
    notifyListeners();

    try {
      final newChild = {
        'childName': childName.trim(),
        'class':     childClass.trim(),
        'division':  childDivision.trim(),
      };

      await _firestore.collection('users').doc(_user!.uid).update({
        'children': FieldValue.arrayUnion([newChild]),
      });
      await _firestore.collection('parents').doc(_user!.uid).update({
        'children': FieldValue.arrayUnion([newChild]),
      });

      final studentDoc = _firestore.collection('students').doc();
      await studentDoc.set({
        'studentName': childName.trim(),
        'name':        childName.trim(),
        'className':   childClass.trim(),
        'division':    childDivision.trim(),
        'parentUid':   _user!.uid,
        'parentName':  _parentName,
        'role':        'student',
        'rollNo':      '',
        'createdAt':   FieldValue.serverTimestamp(),
      });

      _children.add(Map<String, String>.from({
        'childName': childName.trim(),
        'class':     childClass.trim(),
        'division':  childDivision.trim(),
      }));

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('children', jsonEncode(_children));

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to add child. Try again.';
      debugPrint('Add child error: $e');
      notifyListeners();
      return false;
    }
  }

  Future<bool> removeChild(int index) async {
    if (_user == null || _role != 'parent') return false;
    if (_children.length <= 1) {
      _errorMessage = 'You must have at least one child linked.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    notifyListeners();

    try {
      _children.removeAt(index);

      if (_selectedChildIndex >= _children.length) {
        _selectedChildIndex = _children.length - 1;
      }
      _updateSelectedChildFields();

      await _firestore.collection('users').doc(_user!.uid).update({
        'children': _children
            .map((c) => {
                  'childName': c['childName'],
                  'class':     c['class'],
                  'division':  c['division'],
                })
            .toList(),
      });
      await _firestore.collection('parents').doc(_user!.uid).update({
        'children': _children
            .map((c) => {
                  'childName': c['childName'],
                  'class':     c['class'],
                  'division':  c['division'],
                })
            .toList(),
      });

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('children',       jsonEncode(_children));
      await prefs.setInt('selectedChildIndex', _selectedChildIndex);
      await prefs.setString('childName',       _childName);
      await prefs.setString('childClass',      _childClass);
      await prefs.setString('childDivision',   _childDivision);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to remove child. Try again.';
      notifyListeners();
      return false;
    }
  }

  Future<void> refreshParentData() async {
    if (_user != null && _role == 'parent') {
      await _loadUserData(_user!.uid);
    }
  }

  // ════════════════════════════════════════════
  //              AUTH METHODS
  // ════════════════════════════════════════════

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      final result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      await _loadUserData(result.user!.uid);
      await NotificationService.saveTokenToUser(result.user!.uid);

      if (_role.isEmpty) {
        _errorMessage = 'Account not found. Please register.';
        await _auth.signOut();
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if ((_role == 'parent' || _role == 'teacher') && _approvalStatus == 'rejected') {
        _errorMessage = 'Your registration was rejected. Please contact the school.';
        await _auth.signOut();
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _errorMessage = _getErrorMessage(e.code);
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Something went wrong. Try again.';
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();
    try {
      _approvalListener?.cancel();
      _approvalListener = null;
      await _auth.signOut();
      await _clearLocalData();
      _user = null;
      _role = '';
    } catch (e) {
      debugPrint('Logout error: $e');
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _clearLocalData() async {
    _approvalListener?.cancel();
    _approvalListener = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    // ─── Reset all fields ───
    _role               = '';
    _approvalStatus     = '';
    _parentName         = '';
    _childName          = '';
    _childClass         = '';
    _childDivision      = '';
    _phone              = '';
    _errorMessage       = '';
    _children           = [];
    _selectedChildIndex = 0;
    _studentName        = '';
    _studentClass       = '';
    _studentDivision    = '';
    _studentRollNo      = '';
    _teacherName        = '';
    _teacherEmail       = '';
    _teacherPhone       = '';
    _teacherSubject     = '';
    _teacherEmployeeId  = '';
    _assignedClasses    = [];
  }

  // ════════════════════════════════════════════
  //           APPROVAL LISTENER
  // ════════════════════════════════════════════

  void _listenToApprovalStatus(String uid) {
    _approvalListener?.cancel();
    _approvalListener = FirebaseFirestore.instance
        .collection('registrationRequests')
        .doc(uid)
        .snapshots()
        .listen((doc) async {
      if (!doc.exists) return;
      final data = doc.data() as Map<String, dynamic>;
      final newStatus = data['status'] as String? ?? '';
      if (newStatus == 'approved' && _approvalStatus != 'approved') {
        _approvalStatus = 'approved';
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('approvalStatus', 'approved');
        await NotificationService.showInstantNotification(
          'Registration Approved!',
          'Your registration has been approved. You now have full access.',
        );
        await _loadUserData(uid);
        notifyListeners();
      }
    });
  }

  // ════════════════════════════════════════════
  //              ERROR MESSAGES
  // ════════════════════════════════════════════



  String _getErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try later.';
      case 'invalid-credential':
        return 'Invalid email or password.';
      default:
        return 'Login failed. Please try again.';
    }
  }

  String _getRegisterErrorMessage(String code) {
    switch (code) {
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'operation-not-allowed':
        return 'Registration is currently disabled.';
      default:
        return 'Registration failed. Please try again.';
    }
  }
}
