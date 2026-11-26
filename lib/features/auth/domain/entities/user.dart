import 'package:equatable/equatable.dart';

class User extends Equatable {
  final String id;
  final String name;
  final String email;
  final String role;
  final bool pendingApproval;
  final bool active;

  const User({
    required this.id,
    required this.name,
    required this.email,
    this.role = '',
    this.pendingApproval = false,
    this.active = true,
  });

  @override
  List<Object?> get props => [id, name, email, role, pendingApproval, active];
}
