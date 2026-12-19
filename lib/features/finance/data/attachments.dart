import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../domain/ledger.dart';

/// Tipos aceitos como anexo: PDF, Word e fotos.
const attachmentTypes = [
  'pdf',
  'doc',
  'docx',
  'jpg',
  'jpeg',
  'png',
  'heic',
  'webp',
];

/// Pasta privada do app. Os arquivos ficam no aparelho e não vão para a nuvem.
Future<Directory> _folder() async {
  final root = await getApplicationDocumentsDirectory();
  return Directory('${root.path}/attachments').create(recursive: true);
}

String _extension(String name) {
  final dot = name.lastIndexOf('.');
  return dot < 0 ? '' : name.substring(dot).toLowerCase();
}

/// Escolhe arquivos no aparelho. Cancelar devolve lista vazia.
Future<List<PlatformFile>> pickAttachments() => FilePicker.pickFiles(
  type: FileType.custom,
  allowedExtensions: attachmentTypes,
);

/// Copia o arquivo para a pasta do app e devolve a referência gravada na conta.
Future<Attachment> storeAttachment(String sourcePath, String name) async {
  final dir = await _folder();
  final id = const Uuid().v4();
  await File(sourcePath).copy('${dir.path}/$id${_extension(name)}');
  return Attachment(id, name);
}

/// Arquivo no aparelho, ou null se ele não existe neste aparelho.
Future<File?> attachmentFile(Attachment attachment) async {
  final dir = await _folder();
  final file = File(
    '${dir.path}/${attachment.id}${_extension(attachment.name)}',
  );
  return await file.exists() ? file : null;
}

Future<void> deleteAttachment(Attachment attachment) async {
  final file = await attachmentFile(attachment);
  await file?.delete();
}
