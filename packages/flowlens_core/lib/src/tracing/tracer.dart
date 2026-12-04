import 'package:uuid/uuid.dart';

import '../models/span.dart';
import 'trace_context.dart';

class Tracer {
  final Uuid _uuid = Uuid();
  final Map<String, Span> _spans = {};
  Span startRootSpan({required String name}) {
    final traceId = _uuid.v4();
    final spanId = _uuid.v4();
    final span = Span(
      spanId: spanId,
      traceId: traceId,
      name: name,
      parentSpanId: null,
      startTime: DateTime.now(),
      status: SpanStatus.running,
    );
    _spans[span.spanId] = span;
    return span;
  }

  Span startChildSpan({
    required TraceContext traceContext,
    required String name,
  }) {
    final spanId = _uuid.v4();
    final span = Span(
      spanId: spanId,
      traceId: traceContext.traceId,
      parentSpanId: traceContext.parentSpanId,
      name: name,
      startTime: DateTime.now(),
      status: SpanStatus.running,
    );
    _spans[span.spanId] = span;
    return span;
  }

  Span? finishSpan({required String spanId}) {
    final span = _spans[spanId];
    if (span == null) {
      return null;
    }
    if (span.status != SpanStatus.running) {
      return span;
    }
    final updatedSpan = span.copyWith(
      status: SpanStatus.success,
      endTime: DateTime.now(),
    );
    _spans[spanId] = updatedSpan;
    return updatedSpan;
  }

  Span? failSpan({
    required String spanId,
    required Object error,
    required StackTrace stackTrace,
  }) {
    final span = _spans[spanId];
    if (span == null) {
      return null;
    }
    if (span.status != SpanStatus.running) {
      return span;
    }
    final updatedSpan = span.copyWith(
      status: SpanStatus.error,
      endTime: DateTime.now(),
      errorMessage: error.toString(),
      stackTrace: stackTrace,
      errorType: error.runtimeType.toString(),
    );
    _spans[spanId] = updatedSpan;
    return updatedSpan;
  }
}
