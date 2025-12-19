/// ============================================================================
/// EasyStocktake - Serviço de Importação/Exportação
/// ============================================================================
/// Este arquivo implementa o serviço de importação e exportação de dados.
/// Suporta importação de produtos via CSV/Excel e exportação de relatórios
/// de inventário para Excel.
/// ============================================================================
library;

import 'dart:io';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../database/database_helper.dart';
import '../models/models.dart';

/// Serviço de importação e exportação de dados
class ImportExportService {
  // Instância singleton
  static final ImportExportService _instance = ImportExportService._internal();
  factory ImportExportService() => _instance;
  ImportExportService._internal();

  // Referência ao banco de dados
  final _db = DatabaseHelper();

  // Formatador de data/hora
  final _dateFormat = DateFormat('dd/MM/yyyy HH:mm:ss');

  // ============================================================================
  // IMPORTAÇÃO DE PRODUTOS
  // ============================================================================

  /// Seleciona e importa arquivo de produtos (CSV ou Excel)
  Future<ImportResult> importProducts(String inventoryId) async {
    try {
      // Abre o seletor de arquivos
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'xlsx', 'xls'],
      );

      if (result == null || result.files.isEmpty) {
        return ImportResult.cancelled();
      }

      final file = result.files.first;
      final path = file.path;

      if (path == null) {
        return ImportResult.failure('Não foi possível acessar o arquivo.');
      }

      // Processa o arquivo baseado na extensão
      if (file.extension?.toLowerCase() == 'csv') {
        return await _importFromCsv(path, inventoryId);
      } else {
        return await _importFromExcel(path, inventoryId);
      }
    } catch (e) {
      return ImportResult.failure('Erro ao importar: ${e.toString()}');
    }
  }

  /// Importa produtos de um arquivo CSV
  Future<ImportResult> _importFromCsv(String path, String inventoryId) async {
    try {
      final file = File(path);
      final content = await file.readAsString();

      // Parse do CSV
      final rows = const CsvToListConverter().convert(content, eol: '\n');

      if (rows.isEmpty) {
        return ImportResult.failure('O arquivo está vazio.');
      }

      // Remove o cabeçalho (primeira linha)
      final dataRows = rows.skip(1).toList();

      if (dataRows.isEmpty) {
        return ImportResult.failure('O arquivo não contém dados.');
      }

      // Converte para produtos
      final products = <Product>[];
      final errors = <String>[];

      for (var i = 0; i < dataRows.length; i++) {
        try {
          final row = dataRows[i];
          if (row.length < 5) {
            errors.add('Linha ${i + 2}: número insuficiente de colunas');
            continue;
          }

          final product = Product.fromCsvRow(row, inventoryId);
          if (product.isValid) {
            products.add(product);
          } else {
            errors.add('Linha ${i + 2}: dados inválidos (SKU ou EAN vazios)');
          }
        } catch (e) {
          errors.add('Linha ${i + 2}: erro ao processar - ${e.toString()}');
        }
      }

      if (products.isEmpty) {
        return ImportResult.failure(
          'Nenhum produto válido encontrado.\n${errors.join('\n')}',
        );
      }

      // Salva os produtos no banco
      await _db.insertProducts(products);

      // Atualiza estatísticas do inventário
      await _db.updateInventoryStats(inventoryId);

      return ImportResult.success(
        importedCount: products.length,
        errorCount: errors.length,
        errors: errors,
      );
    } catch (e) {
      return ImportResult.failure('Erro ao processar CSV: ${e.toString()}');
    }
  }

  /// Importa produtos de um arquivo Excel
  Future<ImportResult> _importFromExcel(String path, String inventoryId) async {
    try {
      final file = File(path);
      final bytes = await file.readAsBytes();
      final excel = Excel.decodeBytes(bytes);

      // Pega a primeira planilha
      final sheetName = excel.tables.keys.first;
      final sheet = excel.tables[sheetName];

      if (sheet == null || sheet.rows.isEmpty) {
        return ImportResult.failure('A planilha está vazia.');
      }

      // Remove o cabeçalho (primeira linha)
      final dataRows = sheet.rows.skip(1).toList();

      if (dataRows.isEmpty) {
        return ImportResult.failure('A planilha não contém dados.');
      }

      // Converte para produtos
      final products = <Product>[];
      final errors = <String>[];

      for (var i = 0; i < dataRows.length; i++) {
        try {
          final row = dataRows[i];
          if (row.length < 5) {
            errors.add('Linha ${i + 2}: número insuficiente de colunas');
            continue;
          }

          // Extrai valores das células
          final values =
              row.map((cell) => cell?.value?.toString() ?? '').toList();

          final product = Product(
            sku: values[0].trim(),
            ean: values[1].trim(),
            description: values[2].trim(),
            location: values[3].trim(),
            theoreticalQuantity: double.tryParse(values[4]) ?? 0.0,
            inventoryId: inventoryId,
          );

          if (product.isValid) {
            products.add(product);
          } else {
            errors.add('Linha ${i + 2}: dados inválidos (SKU ou EAN vazios)');
          }
        } catch (e) {
          errors.add('Linha ${i + 2}: erro ao processar - ${e.toString()}');
        }
      }

      if (products.isEmpty) {
        return ImportResult.failure(
          'Nenhum produto válido encontrado.\n${errors.join('\n')}',
        );
      }

      // Salva os produtos no banco
      await _db.insertProducts(products);

      // Atualiza estatísticas do inventário
      await _db.updateInventoryStats(inventoryId);

      return ImportResult.success(
        importedCount: products.length,
        errorCount: errors.length,
        errors: errors,
      );
    } catch (e) {
      return ImportResult.failure('Erro ao processar Excel: ${e.toString()}');
    }
  }

  // ============================================================================
  // EXPORTAÇÃO DE RELATÓRIOS
  // ============================================================================

  /// Exporta o relatório do inventário para Excel
  Future<ExportResult> exportInventoryReport(String inventoryId) async {
    try {
      // Busca dados do inventário
      final inventory = await _db.getInventoryById(inventoryId);
      if (inventory == null) {
        return ExportResult.failure('Inventário não encontrado.');
      }

      // Busca dados para exportação
      final data = await _db.getExportData(inventoryId);

      if (data.isEmpty) {
        return ExportResult.failure('Não há dados para exportar.');
      }

      // Cria o arquivo Excel
      final excel = Excel.createExcel();
      final sheet = excel['Inventário'];

      // Remove a planilha padrão
      excel.delete('Sheet1');

      // Cabeçalho
      final headers = [
        'SKU',
        'EAN',
        'Local',
        'Descrição',
        'Qtd. Teórica',
        '1ª Contagem',
        'Operador 1',
        'Data/Hora 1',
        '2ª Contagem',
        'Operador 2',
        'Data/Hora 2',
        '3ª Contagem',
        'Operador 3',
        'Data/Hora 3',
        'Qtd. Final',
        'Divergência',
      ];

      // Adiciona cabeçalho
      for (var i = 0; i < headers.length; i++) {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0))
          ..value = TextCellValue(headers[i])
          ..cellStyle = CellStyle(
            bold: true,
            backgroundColorHex: ExcelColor.fromHexString('#4472C4'),
            fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
          );
      }

      // Adiciona dados
      for (var rowIndex = 0; rowIndex < data.length; rowIndex++) {
        final row = data[rowIndex];
        final dataRowIndex = rowIndex + 1;

        sheet
            .cell(
              CellIndex.indexByColumnRow(
                columnIndex: 0,
                rowIndex: dataRowIndex,
              ),
            )
            .value = TextCellValue(row['sku']?.toString() ?? '');

        sheet
            .cell(
              CellIndex.indexByColumnRow(
                columnIndex: 1,
                rowIndex: dataRowIndex,
              ),
            )
            .value = TextCellValue(row['ean']?.toString() ?? '');

        sheet
            .cell(
              CellIndex.indexByColumnRow(
                columnIndex: 2,
                rowIndex: dataRowIndex,
              ),
            )
            .value = TextCellValue(row['location']?.toString() ?? '');

        sheet
            .cell(
              CellIndex.indexByColumnRow(
                columnIndex: 3,
                rowIndex: dataRowIndex,
              ),
            )
            .value = TextCellValue(row['description']?.toString() ?? '');

        sheet
            .cell(
              CellIndex.indexByColumnRow(
                columnIndex: 4,
                rowIndex: dataRowIndex,
              ),
            )
            .value = DoubleCellValue(
          row['theoretical_quantity'] as double? ?? 0,
        );

        // 1ª Contagem
        if (row['count1_quantity'] != null) {
          sheet
              .cell(
                CellIndex.indexByColumnRow(
                  columnIndex: 5,
                  rowIndex: dataRowIndex,
                ),
              )
              .value = DoubleCellValue(row['count1_quantity'] as double);
          sheet
              .cell(
                CellIndex.indexByColumnRow(
                  columnIndex: 6,
                  rowIndex: dataRowIndex,
                ),
              )
              .value = TextCellValue(row['count1_user']?.toString() ?? '');
          sheet
              .cell(
                CellIndex.indexByColumnRow(
                  columnIndex: 7,
                  rowIndex: dataRowIndex,
                ),
              )
              .value = TextCellValue(
            _formatDateTime(row['count1_date']?.toString()),
          );
        }

        // 2ª Contagem
        if (row['count2_quantity'] != null) {
          sheet
              .cell(
                CellIndex.indexByColumnRow(
                  columnIndex: 8,
                  rowIndex: dataRowIndex,
                ),
              )
              .value = DoubleCellValue(row['count2_quantity'] as double);
          sheet
              .cell(
                CellIndex.indexByColumnRow(
                  columnIndex: 9,
                  rowIndex: dataRowIndex,
                ),
              )
              .value = TextCellValue(row['count2_user']?.toString() ?? '');
          sheet
              .cell(
                CellIndex.indexByColumnRow(
                  columnIndex: 10,
                  rowIndex: dataRowIndex,
                ),
              )
              .value = TextCellValue(
            _formatDateTime(row['count2_date']?.toString()),
          );
        }

        // 3ª Contagem
        if (row['count3_quantity'] != null) {
          sheet
              .cell(
                CellIndex.indexByColumnRow(
                  columnIndex: 11,
                  rowIndex: dataRowIndex,
                ),
              )
              .value = DoubleCellValue(row['count3_quantity'] as double);
          sheet
              .cell(
                CellIndex.indexByColumnRow(
                  columnIndex: 12,
                  rowIndex: dataRowIndex,
                ),
              )
              .value = TextCellValue(row['count3_user']?.toString() ?? '');
          sheet
              .cell(
                CellIndex.indexByColumnRow(
                  columnIndex: 13,
                  rowIndex: dataRowIndex,
                ),
              )
              .value = TextCellValue(
            _formatDateTime(row['count3_date']?.toString()),
          );
        }

        // Quantidade Final
        final finalQty = row['final_quantity'] as double?;
        final theoreticalQty = row['theoretical_quantity'] as double? ?? 0;

        if (finalQty != null) {
          sheet
              .cell(
                CellIndex.indexByColumnRow(
                  columnIndex: 14,
                  rowIndex: dataRowIndex,
                ),
              )
              .value = DoubleCellValue(finalQty);

          // Divergência
          final divergence = finalQty - theoreticalQty;
          final cell = sheet.cell(
            CellIndex.indexByColumnRow(columnIndex: 15, rowIndex: dataRowIndex),
          );
          cell.value = DoubleCellValue(divergence);

          if (divergence != 0) {
            cell.cellStyle = CellStyle(
              fontColorHex:
                  divergence > 0
                      ? ExcelColor.fromHexString('#006400')
                      : ExcelColor.fromHexString('#FF0000'),
            );
          }
        }
      }

      // Ajusta largura das colunas
      for (var i = 0; i < headers.length; i++) {
        sheet.setColumnWidth(i, 15);
      }
      sheet.setColumnWidth(3, 40); // Descrição
      sheet.setColumnWidth(7, 20); // Data/Hora
      sheet.setColumnWidth(10, 20);
      sheet.setColumnWidth(13, 20);

      // Salva o arquivo
      final directory = await getApplicationDocumentsDirectory();
      final fileName =
          'inventario_${inventory.name.replaceAll(' ', '_')}_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.xlsx';
      final filePath = '${directory.path}/$fileName';

      final fileBytes = excel.encode();
      if (fileBytes == null) {
        return ExportResult.failure('Erro ao gerar arquivo Excel.');
      }

      final outputFile = File(filePath);
      await outputFile.writeAsBytes(fileBytes);

      return ExportResult.success(filePath: filePath, fileName: fileName);
    } catch (e) {
      return ExportResult.failure('Erro ao exportar: ${e.toString()}');
    }
  }

  /// Compartilha o arquivo exportado
  Future<void> shareFile(String filePath) async {
    await Share.shareXFiles([XFile(filePath)]);
  }

  // ============================================================================
  // BACKUP DO BANCO DE DADOS
  // ============================================================================

  /// Exporta backup completo do banco para CSV
  Future<ExportResult> exportBackup() async {
    try {
      final data = await _db.exportAllData();
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final backupDir = Directory('${directory.path}/backup_$timestamp');
      await backupDir.create(recursive: true);

      // Exporta cada tabela como CSV
      for (final entry in data.entries) {
        final tableName = entry.key;
        final rows = entry.value;

        if (rows.isEmpty) continue;

        final headers = rows.first.keys.toList();
        final csvData = [
          headers,
          ...rows.map(
            (row) => headers.map((h) => row[h]?.toString() ?? '').toList(),
          ),
        ];

        final csv = const ListToCsvConverter().convert(csvData);
        final file = File('${backupDir.path}/$tableName.csv');
        await file.writeAsString(csv);
      }

      return ExportResult.success(
        filePath: backupDir.path,
        fileName: 'backup_$timestamp',
      );
    } catch (e) {
      return ExportResult.failure('Erro ao criar backup: ${e.toString()}');
    }
  }

  // ============================================================================
  // UTILITÁRIOS
  // ============================================================================

  /// Formata data/hora para exibição
  String _formatDateTime(String? isoDate) {
    if (isoDate == null || isoDate.isEmpty) return '';
    try {
      final date = DateTime.parse(isoDate);
      return _dateFormat.format(date);
    } catch (_) {
      return isoDate;
    }
  }
}

/// Resultado da operação de importação
class ImportResult {
  final bool success;
  final bool cancelled;
  final int importedCount;
  final int errorCount;
  final List<String> errors;
  final String? errorMessage;

  ImportResult._({
    required this.success,
    this.cancelled = false,
    this.importedCount = 0,
    this.errorCount = 0,
    this.errors = const [],
    this.errorMessage,
  });

  factory ImportResult.success({
    required int importedCount,
    int errorCount = 0,
    List<String> errors = const [],
  }) {
    return ImportResult._(
      success: true,
      importedCount: importedCount,
      errorCount: errorCount,
      errors: errors,
    );
  }

  factory ImportResult.failure(String message) {
    return ImportResult._(success: false, errorMessage: message);
  }

  factory ImportResult.cancelled() {
    return ImportResult._(success: false, cancelled: true);
  }
}

/// Resultado da operação de exportação
class ExportResult {
  final bool success;
  final String? filePath;
  final String? fileName;
  final String? errorMessage;

  ExportResult._({
    required this.success,
    this.filePath,
    this.fileName,
    this.errorMessage,
  });

  factory ExportResult.success({
    required String filePath,
    required String fileName,
  }) {
    return ExportResult._(
      success: true,
      filePath: filePath,
      fileName: fileName,
    );
  }

  factory ExportResult.failure(String message) {
    return ExportResult._(success: false, errorMessage: message);
  }
}
