import 'package:flowlens_core/flowlens_core.dart';
import 'package:test/test.dart';

void main() {
  final tracer = Tracer();
  test('startRootSpan creates a valid root span', () {
    final tracerSpan = tracer.startRootSpan(name: 'hey');
    expect(tracerSpan.traceId.isNotEmpty, isTrue);
    expect(tracerSpan.spanId.isNotEmpty, isTrue);
    expect(tracerSpan.traceId, isNot(tracerSpan.spanId));
    expect(tracerSpan.status, SpanStatus.running);
    expect(tracerSpan.parentSpanId, isNull);
    expect(tracerSpan.endTime, isNull);
  });
  test('startRootSpan generates unique IDs for separate traces', () {
    final firstSpan = tracer.startRootSpan(name: 'Login');
    final secondSpan = tracer.startRootSpan(name: 'Logout');
    expect(firstSpan.traceId, isNot(secondSpan.traceId));
    expect(firstSpan.spanId, isNot(secondSpan.spanId));
  });
  test('startChildSpan generates unique spanID', () {
    final tracerSpan = tracer.startRootSpan(name: 'hey');
    final tracerChildSpan = tracer.startChildSpan(
      traceContext: TraceContext(
        traceId: tracerSpan.traceId,
        parentSpanId: tracerSpan.spanId,
      ),
      name: 'Hey 2',
    );
    final tracerGrandChildSpan = tracer.startChildSpan(
      traceContext: TraceContext(
        traceId: tracerSpan.traceId,
        parentSpanId: tracerChildSpan.spanId,
      ),
      name: 'Hey 3',
    );

    expect(tracerChildSpan.status, SpanStatus.running);
    expect(tracerGrandChildSpan.status, SpanStatus.running);
    expect(tracerChildSpan.parentSpanId, tracerSpan.spanId);
    expect(tracerChildSpan.traceId, tracerSpan.traceId);
    expect(tracerChildSpan.spanId, isNot(tracerSpan.spanId));
    expect(tracerGrandChildSpan.parentSpanId, tracerChildSpan.spanId);
    expect(tracerGrandChildSpan.traceId, tracerChildSpan.traceId);
    expect(tracerGrandChildSpan.spanId, isNot(tracerChildSpan.spanId));
  });
  test('Verify span has finished', () {
    final tracerSpan = tracer.startRootSpan(name: 'hey');
    final tracerChildSpan = tracer.startChildSpan(
      traceContext: TraceContext(
        traceId: tracerSpan.traceId,
        parentSpanId: tracerSpan.spanId,
      ),
      name: 'Hey 2',
    );

    expect(tracerChildSpan.status, SpanStatus.running);
    expect(tracerChildSpan.parentSpanId, tracerSpan.spanId);
    expect(tracerChildSpan.traceId, tracerSpan.traceId);
    expect(tracerChildSpan.spanId, isNot(tracerSpan.spanId));
    final finishedSpan = tracer.finishSpan(spanId: tracerChildSpan.spanId);
    expect(finishedSpan?.status, SpanStatus.success);
    expect(finishedSpan?.endTime, isNotNull);
  });

  test('finishSpan preserves the original completion time', () {
    final tracerSpan = tracer.startRootSpan(name: 'hey');
    final tracerChildSpan = tracer.startChildSpan(
      traceContext: TraceContext(
        traceId: tracerSpan.traceId,
        parentSpanId: tracerSpan.spanId,
      ),
      name: 'Hey 2',
    );
    final finishedChildSpan = tracer.finishSpan(spanId: tracerChildSpan.spanId);
    expect(finishedChildSpan?.status, SpanStatus.success);
    expect(finishedChildSpan?.endTime, isNotNull);
    expect(finishedChildSpan?.spanId, tracerChildSpan.spanId);
    expect(finishedChildSpan?.traceId, tracerChildSpan.traceId);
    final finishedChildSpan2 = tracer.finishSpan(
      spanId: tracerChildSpan.spanId,
    );
    expect(finishedChildSpan2?.status, SpanStatus.success);
    expect(finishedChildSpan2?.endTime, finishedChildSpan?.endTime);
    expect(finishedChildSpan2?.spanId, tracerChildSpan.spanId);
    expect(finishedChildSpan2?.traceId, tracerChildSpan.traceId);
  });
  test('finishSpan with a nonexistent span ID', () {
    final finishedChildSpan = tracer.finishSpan(spanId: '');
    expect(finishedChildSpan, isNull);
  });
  test('failSpan returns null for a nonexistent span ID', () {
    final stackTrace = StackTrace.current;
    final failedSpan = tracer.failSpan(
      error: 'No span id found',
      spanId: '',
      stackTrace: stackTrace,
    );
    expect(failedSpan, isNull);
  });
  test('failSpan captures error details correctly', () {
    final tracerSpan = tracer.startRootSpan(name: 'hey');
    final tracerChildSpan = tracer.startChildSpan(
      traceContext: TraceContext(
        traceId: tracerSpan.traceId,
        parentSpanId: tracerSpan.spanId,
      ),
      name: 'Hey 2',
    );
    final stackTrace = StackTrace.current;
    final failedSpan = tracer.failSpan(
      spanId: tracerChildSpan.spanId,
      error: FormatException('Invalid number'),
      stackTrace: stackTrace,
    );
    expect(failedSpan?.endTime, isNotNull);
    expect(failedSpan?.status, SpanStatus.error);
    expect(failedSpan?.errorType, "FormatException");
    expect(failedSpan?.errorMessage, "FormatException: Invalid number");
    expect(failedSpan?.stackTrace, same(stackTrace));
  });
  test('failSpan preserves an already completed span', () {
    final tracerSpan = tracer.startRootSpan(name: 'hey');
    final tracerChildSpan = tracer.startChildSpan(
      traceContext: TraceContext(
        traceId: tracerSpan.traceId,
        parentSpanId: tracerSpan.spanId,
      ),
      name: 'Hey 2',
    );

    expect(tracerChildSpan.status, SpanStatus.running);
    expect(tracerChildSpan.parentSpanId, tracerSpan.spanId);
    expect(tracerChildSpan.traceId, tracerSpan.traceId);
    expect(tracerChildSpan.spanId, isNot(tracerSpan.spanId));
    final finishedSpan = tracer.finishSpan(spanId: tracerChildSpan.spanId);
    expect(finishedSpan?.status, SpanStatus.success);
    expect(finishedSpan?.endTime, isNotNull);
    final stackTrace = StackTrace.current;
    final failedSpan = tracer.failSpan(
      spanId: tracerChildSpan.spanId,
      error: FormatException('Invalid number'),
      stackTrace: stackTrace,
    );
    expect(failedSpan?.status, SpanStatus.success);
    expect(failedSpan?.endTime, finishedSpan?.endTime);
  });
}
