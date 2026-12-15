typedef Json = Map<String, dynamic>;

class User {
  User.fromJson(Json j)
    : id = j['id'] as int,
      name = j['name'] as String,
      email = j['email'] as String,
      nim = j['nim'] as String? ?? '',
      angkatan = j['angkatan'] as int?,
      profileComplete = j['profile_complete'] == true || j['role'] == 'admin',
      department = j['department'] as String,
      phone = j['phone'] as String,
      role = j['role'] as String;
  final int id;
  final String name, email, nim, department, phone, role;
  final bool profileComplete;
  final int? angkatan;
  bool get isAdmin => role == 'admin';
}

class Inventory {
  Inventory.fromJson(Json j)
    : id = j['id'] as int,
      name = j['name'] as String,
      code = j['code'] as String,
      category = j['category'] as String,
      organization = j['organization'] as String,
      description = j['description'] as String,
      location = j['location'] as String,
      total = j['total'] as int,
      maintenance = (j['maintenance'] as int?) ?? 0,
      available = j['available'] as int,
      maxDays = j['max_days'] as int,
      icon = j['icon'] as String,
      color = j['color'] as String,
      isFavorite = j['is_favorite'] as bool;
  final int id, total, maintenance, available, maxDays;
  final String name,
      code,
      category,
      organization,
      description,
      location,
      icon,
      color;
  final bool isFavorite;
  Json toInput() => {
    'name': name,
    'code': code,
    'category': category,
    'organization': organization,
    'description': description,
    'location': location,
    'total': total,
    'maintenance': maintenance,
    'max_days': maxDays,
    'icon': icon,
    'color': color,
  };
}

class Loan {
  Loan.fromJson(Json j)
    : id = j['id'] as int,
      itemId = j['item_id'] as int,
      quantity = j['quantity'] as int,
      itemName = j['item_name'] as String,
      itemIcon = j['item_icon'] as String,
      itemColor = j['item_color'] as String,
      reference = j['reference'] as String,
      status = j['status'] as String,
      purpose = j['purpose'] as String,
      organization = j['organization'] as String,
      location = j['location'] as String,
      borrowerName = j['borrower_name'] as String,
      borrowerNim = j['borrower_nim'] as String,
      borrowerDepartment = j['borrower_department'] as String? ?? '',
      borrowerYear = j['borrower_angkatan'] as int?,
      adminNote = j['admin_note'] as String,
      returnCondition = j['return_condition'] as String,
      start = DateTime.parse(j['start_date'] as String),
      end = DateTime.parse(j['end_date'] as String),
      overdue = j['overdue'] as bool,
      pickupExpired = j['pickup_expired'] as bool,
      events = ((j['events'] as List?) ?? []).cast<Json>();
  final int id, itemId, quantity;
  final String itemName,
      itemIcon,
      itemColor,
      reference,
      status,
      purpose,
      organization,
      location;
  final int? borrowerYear;
  final String borrowerName,
      borrowerNim,
      borrowerDepartment,
      adminNote,
      returnCondition;
  final DateTime start, end;
  final bool overdue, pickupExpired;
  final List<Json> events;
}

class Notice {
  Notice.fromJson(Json j)
    : id = j['id'] as int,
      title = j['title'] as String,
      body = j['body'] as String,
      loanId = j['loan_id'] as int?,
      isRead = j['is_read'] == 1,
      createdAt = DateTime.parse(j['created_at'] as String);
  final int id;
  final int? loanId;
  final String title, body;
  final bool isRead;
  final DateTime createdAt;
}
