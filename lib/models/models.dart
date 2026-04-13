// Safe int parse helper — handles null and double-typed JSON numbers
int _int(dynamic v, [int fallback = 0]) =>
    v == null ? fallback : (v as num).toInt();

class User {
  final int id;
  final String name;
  final String username;
  final String email;
  final String jobPosition;
  final String? phone;
  final String? profilePicture;

  User({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.jobPosition,
    this.phone,
    this.profilePicture,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
        id:           _int(json['id']),
        name:         json['fullName'] ?? json['name'] ?? '',
        username:     json['username'] ?? '',
        email:        json['email'] ?? '',
        jobPosition:  json['jobPosition'] ?? '',
        phone:        json['phone'],
        profilePicture: json['profilePicture'],
      );

  bool get isAdmin        => jobPosition == 'admin';
  bool get isProductOwner => jobPosition == 'product_owner';
  bool get isDeveloper    =>
      jobPosition == 'frontend' ||
      jobPosition == 'backend'  ||
      jobPosition == 'developer' ||
      jobPosition == 'frontend_developer' ||
      jobPosition == 'backend_developer';
  bool get isQA => jobPosition == 'qa';

  String get workspaceLabel {
    if (isAdmin)        return 'Admin Dashboard';
    if (isProductOwner) return 'Owner Workspace';
    if (isDeveloper)    return 'Dev Workspace';
    if (isQA)           return 'QA Workspace';
    return 'Management';
  }

  String get roleDisplay => jobPosition.replaceAll('_', ' ').toUpperCase();
}

class Project {
  final int id;
  final String name;
  final String? description;
  final String status;
  final String? startDate;
  final String? endDate;

  Project({
    required this.id,
    required this.name,
    this.description,
    required this.status,
    this.startDate,
    this.endDate,
  });

  factory Project.fromJson(Map<String, dynamic> json) => Project(
        id:          _int(json['id']),
        name:        json['name'] ?? '',
        description: json['description'],
        status:      json['status'] ?? 'active',
        startDate:   json['startDate'],
        endDate:     json['endDate'],
      );
}

class Sprint {
  final int id;
  final String name;
  final String status;
  final String? startDate;
  final String? endDate;
  final int projectId;
  final String? goal;

  Sprint({
    required this.id,
    required this.name,
    required this.status,
    this.startDate,
    this.endDate,
    required this.projectId,
    this.goal,
  });

  factory Sprint.fromJson(Map<String, dynamic> json) => Sprint(
        id:        _int(json['id']),
        name:      json['name'] ?? '',
        status:    json['status'] ?? 'planned',
        startDate: json['startDate'],
        endDate:   json['endDate'],
        projectId: _int(json['projectId']),
        goal:      json['goal'],
      );
}

class Epic {
  final int id;
  final String title;
  final String? description;
  final String status;
  final int projectId;
  final String? color;

  Epic({
    required this.id,
    required this.title,
    this.description,
    required this.status,
    required this.projectId,
    this.color,
  });

  factory Epic.fromJson(Map<String, dynamic> json) => Epic(
        id:          _int(json['id']),
        title:       json['title'] ?? '',
        description: json['description'],
        status:      json['status'] ?? 'open',
        projectId:   _int(json['projectId']),
        color:       json['color'],
      );
}

class Story {
  final int id;
  final String title;
  final String? description;
  final String status;
  final int projectId;
  final int? epicId;
  final int? sprintId;
  final int? storyPoints;
  final String? priority;
  final bool hasBugs;
  final List<int>? assigneeIds;

  Story({
    required this.id,
    required this.title,
    this.description,
    required this.status,
    required this.projectId,
    this.epicId,
    this.sprintId,
    this.storyPoints,
    this.priority,
    this.hasBugs = false,
    this.assigneeIds,
  });

  factory Story.fromJson(Map<String, dynamic> json) => Story(
        id:          _int(json['id']),
        title:       json['title'] ?? '',
        description: json['description'],
        status:      json['status'] ?? 'todo',
        projectId:   _int(json['projectId']),
        epicId:      json['epicId']    != null ? _int(json['epicId'])    : null,
        sprintId:    json['sprintId']  != null ? _int(json['sprintId'])  : null,
        storyPoints: json['storyPoints'] != null ? _int(json['storyPoints']) : null,
        priority:    json['priority'],
        hasBugs:     json['hasBugs'] == true,
        assigneeIds: json['assigneeIds'] != null
            ? List<int>.from((json['assigneeIds'] as List).map((e) => _int(e)))
            : null,
      );
}

class AppTask {
  final int id;
  final String title;
  final String? description;
  final String status;
  final int? projectId;
  final int? assigneeId;
  final String? startDate;
  final String? endDate;
  final String? priority;
  final List<Map<String, dynamic>>? assignees;

  AppTask({
    required this.id,
    required this.title,
    this.description,
    required this.status,
    this.projectId,
    this.assigneeId,
    this.startDate,
    this.endDate,
    this.priority,
    this.assignees,
  });

  // Backward-compat alias used by tasks_screen
  String? get dueDate => endDate;

  factory AppTask.fromJson(Map<String, dynamic> json) => AppTask(
        id:          _int(json['id']),
        title:       json['title'] ?? '',
        description: json['description'],
        status:      json['status'] ?? 'pending',
        projectId:   json['projectId'] != null ? _int(json['projectId']) : null,
        assigneeId:  json['assigneeId'] != null ? _int(json['assigneeId']) : null,
        startDate:   json['startDate'],
        endDate:     json['endDate'] ?? json['dueDate'],
        priority:    json['priority'],
        assignees:   json['assignees'] != null
            ? List<Map<String, dynamic>>.from(json['assignees'])
            : null,
      );
}

class Bug {
  final int id;
  final String title;
  final String? description;
  final String status;
  final String severity;
  final int projectId;
  final int? storyId;
  final int? reportedById;
  final int? assignedToId;
  final String? createdAt;

  Bug({
    required this.id,
    required this.title,
    this.description,
    required this.status,
    required this.severity,
    required this.projectId,
    this.storyId,
    this.reportedById,
    this.assignedToId,
    this.createdAt,
  });

  factory Bug.fromJson(Map<String, dynamic> json) => Bug(
        id:            _int(json['id']),
        title:         json['title'] ?? '',
        description:   json['description'],
        status:        json['status'] ?? 'open',
        severity:      json['severity'] ?? 'medium',
        projectId:     _int(json['projectId']),
        storyId:       json['storyId']       != null ? _int(json['storyId'])       : null,
        reportedById:  json['reportedById']  != null ? _int(json['reportedById'])  : null,
        assignedToId:  json['assignedToId']  != null ? _int(json['assignedToId'])  : null,
        createdAt:     json['createdAt'],
      );
}

class AppNotification {
  final int id;
  final String title;
  final String message;
  final bool isRead;
  final String? type;
  final String? entityType;
  final int? entityId;
  final String? createdAt;

  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.isRead,
    this.type,
    this.entityType,
    this.entityId,
    this.createdAt,
  });

  String get priority {
    switch (type) {
      case 'bug_reported':
      case 'returned_to_dev':
        return 'high';
      case 'task_assigned':
      case 'moved_to_testing':
      case 'task_approved':
      case 'sprint_started':
      case 'sprint_completed':
        return 'medium';
      default:
        return 'low';
    }
  }

  String get timeAgo {
    if (createdAt == null) return '';
    try {
      final dt = DateTime.parse(createdAt!);
      final diff = DateTime.now().difference(dt);
      if (diff.inSeconds < 60) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      if (diff.inDays < 7) return '${diff.inDays}d ago';
      return '${(diff.inDays / 7).floor()}w ago';
    } catch (_) {
      return '';
    }
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id:         _int(json['id']),
        title:      json['title'] ?? '',
        message:    json['message'] ?? '',
        isRead:     json['isRead'] == true,
        type:       json['type'],
        entityType: json['entityType'],
        entityId:   json['entityId'] != null ? _int(json['entityId']) : null,
        createdAt:  json['createdAt'],
      );
}

class DashboardKpi {
  final int totalProjects;
  final int activeSprints;
  final int totalStories;
  final int completedStories;
  final int openBugs;
  final int totalUsers;
  final int totalTasks;
  final int completedTasks;
  final int pendingTasks;
  final int inProgressTasks;
  final int overdueTasks;
  final int activeProjects;

  DashboardKpi({
    required this.totalProjects,
    required this.activeSprints,
    required this.totalStories,
    required this.completedStories,
    required this.openBugs,
    required this.totalUsers,
    this.totalTasks       = 0,
    this.completedTasks   = 0,
    this.pendingTasks     = 0,
    this.inProgressTasks  = 0,
    this.overdueTasks     = 0,
    this.activeProjects   = 0,
  });

  factory DashboardKpi.fromJson(Map<String, dynamic> json) => DashboardKpi(
        totalProjects:    _int(json['totalProjects']),
        activeSprints:    _int(json['activeSprints']),
        totalStories:     _int(json['totalStories']),
        completedStories: _int(json['completedStories']),
        openBugs:         _int(json['openBugs']),
        totalUsers:       _int(json['totalUsers']),
        totalTasks:       _int(json['totalTasks']),
        completedTasks:   _int(json['completedTasks']),
        pendingTasks:     _int(json['pendingTasks']),
        inProgressTasks:  _int(json['inProgressTasks']),
        overdueTasks:     _int(json['overdueTasks']),
        activeProjects:   _int(json['activeProjects']),
      );
}
