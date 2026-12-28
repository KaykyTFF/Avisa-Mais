import '../../core/errors/app_exception.dart';
import '../models/user_model.dart';

/// Contas locais padrão de responsáveis de setor para modo offline/demo e testes.
abstract final class LocalSectorAccounts {
  static const String defaultPassword = String.fromEnvironment(
    'LOCAL_SECTOR_PASSWORD',
    defaultValue: '1234',
  );

  static const List<UserModel> accounts = [
    UserModel(
      id: 'staff_info',
      name: 'Informática',
      email: 'informatica@ifpi.edu.br',
      matricula: '',
      campus: 'Campus Paulistana',
      campusId: 'c1',
      sector: 'Informática',
      sectorId: 'c1_s1',
      role: 'STAFF',
    ),
    UserModel(
      id: 'staff_adm',
      name: 'Administrativo',
      email: 'administrativo@ifpi.edu.br',
      matricula: '',
      campus: 'Campus Paulistana',
      campusId: 'c1',
      sector: 'Administrativo',
      sectorId: 'c1_s2',
      role: 'STAFF',
    ),
    UserModel(
      id: 'staff_agro',
      name: 'Agropecuária',
      email: 'agropecuaria@ifpi.edu.br',
      matricula: '',
      campus: 'Campus Paulistana',
      campusId: 'c1',
      sector: 'Agropecuária',
      sectorId: 'c1_s3',
      role: 'STAFF',
    ),
    UserModel(
      id: 'staff_bib',
      name: 'Biblioteca',
      email: 'biblioteca@ifpi.edu.br',
      matricula: '',
      campus: 'Campus Paulistana',
      campusId: 'c1',
      sector: 'Biblioteca',
      sectorId: 'c1_s4',
      role: 'STAFF',
    ),
    UserModel(
      id: 'staff_quim',
      name: 'Química',
      email: 'quimica@ifpi.edu.br',
      matricula: '',
      campus: 'Campus Paulistana',
      campusId: 'c1',
      sector: 'Química',
      sectorId: 'c1_s5',
      role: 'STAFF',
    ),
    UserModel(
      id: 'staff_min',
      name: 'Mineração',
      email: 'mineracao@ifpi.edu.br',
      matricula: '',
      campus: 'Campus Paulistana',
      campusId: 'c1',
      sector: 'Mineração',
      sectorId: 'c1_s6',
      role: 'STAFF',
    ),
    UserModel(
      id: 'staff_manut',
      name: 'Manutenção',
      email: 'manutencao@ifpi.edu.br',
      matricula: '',
      campus: 'Campus Paulistana',
      campusId: 'c1',
      sector: 'Manutenção',
      sectorId: 'c1_s7',
      role: 'STAFF',
    ),
  ];

  static UserModel authenticate(String identifier, String password) {
    final normalizedId = _fold(identifier);
    if (normalizedId.isEmpty || password.trim().isEmpty) {
      throw AppException.validation(
        details: const ['Informe o setor e a senha para entrar.'],
      );
    }

    for (final account in accounts) {
      final matches = _fold(account.email) == normalizedId ||
          _fold(account.name) == normalizedId ||
          _fold(account.sector ?? '') == normalizedId ||
          _fold('setor ${account.sector ?? ''}') == normalizedId;
      if (matches && password == defaultPassword) {
        return account;
      }
    }

    throw const AppException(
      statusCode: 401,
      code: 'INVALID_CREDENTIALS',
      message: 'Setor ou senha inválidos.',
      details: [
        'Verifique o nome/e-mail do setor e a senha informada (ex.: Informática / 1234).',
      ],
    );
  }

  static String _fold(String raw) {
    return raw
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[áàâã]'), 'a')
        .replaceAll(RegExp(r'[éèê]'), 'e')
        .replaceAll(RegExp(r'[íìî]'), 'i')
        .replaceAll(RegExp(r'[óòôõ]'), 'o')
        .replaceAll(RegExp(r'[úùû]'), 'u')
        .replaceAll('ç', 'c');
  }
}
