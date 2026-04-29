class VaultItem {
  const VaultItem({
    required this.id,
    required this.userId,
    required this.containerId,
    required this.title,
    required this.filePath,
    required this.fileName,
    required this.fileType,
    required this.mimeType,
    required this.fileSize,
    required this.createdAt,
    this.expiresAt,
  });

  final String id;
  final String userId;
  final String containerId;
  final String title;
  final String filePath;
  final String fileName;
  final String fileType;
  final String mimeType;
  final int fileSize;
  final DateTime createdAt;
  final DateTime? expiresAt;

  bool get isImage => fileType == 'image' || mimeType.startsWith('image/');

  factory VaultItem.fromJson(Map<String, dynamic> json) {
    return VaultItem(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      containerId: json['container_id'] as String,
      title: (json['title'] as String?) ?? '',
      filePath: json['file_path'] as String,
      fileName: json['file_name'] as String,
      fileType: json['file_type'] as String,
      mimeType: json['mime_type'] as String,
      fileSize: json['file_size'] as int,
      createdAt: DateTime.parse(json['created_at'] as String),
      expiresAt: json['expires_at'] == null
          ? null
          : DateTime.parse(json['expires_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'container_id': containerId,
      'title': title,
      'file_path': filePath,
      'file_name': fileName,
      'file_type': fileType,
      'mime_type': mimeType,
      'file_size': fileSize,
      'created_at': createdAt.toIso8601String(),
      'expires_at': expiresAt?.toIso8601String(),
    };
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'container_id': containerId,
      'user_id': userId,
      'title': title,
      'file_path': filePath,
      'file_name': fileName,
      'file_type': fileType,
      'mime_type': mimeType,
      'file_size': fileSize,
      'expires_at': expiresAt?.toIso8601String(),
    };
  }
}
