import 'report.dart';

/*
 * Pagina di segnalazioni restituita dal backend.
 *
 * Utilizzata per la ricerca e la paginazione.
 */
class ReportPage {
  final List<Report> reports;
  final int totalElements;
  final int totalPages;
  final int page;
  final int size;

  const ReportPage({
    required this.reports,
    required this.totalElements,
    required this.totalPages,
    required this.page,
    required this.size,
  });

  factory ReportPage.fromJson(Map<String, dynamic> json) {
    return ReportPage(
      reports: (json['reports'] as List<dynamic>)
          .map((item) => Report.fromJson(item as Map<String, dynamic>))
          .toList(),
      totalElements: json['totalElements'] as int,
      totalPages: json['totalPages'] as int,
      page: json['page'] as int,
      size: json['size'] as int,
    );
  }

  bool get hasNextPage => page + 1 < totalPages;

  bool get hasPreviousPage => page > 0;
}
