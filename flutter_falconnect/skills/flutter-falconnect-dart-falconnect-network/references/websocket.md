# WebSocket

`package: dart_falconnect` (client, interceptors, exceptions). Models `SocketOptions`, `SocketResponse`, `JsonSocketResponse`, `BinarySocketResponse`, `BaseSocketRequestBody` are in `dart_falmodel`.

## `SocketClient` lifecycle

```dart
// SocketOptions and SocketResponse are from dart_falmodel; jsonEncode and jsonDecode
// are from dart:convert; Backoff is from resilience (re-exported by dart_faltool); Price is your own.
class PriceSocket extends SocketClient {
  PriceSocket({super.ioAdapter, super.backoff}) : super('wss://example.com/ws');

  @override
  void setupConfig(SocketOptions configs) {
    configs.retryLimit = 5; // default 3; reconnect attempts per outage
  }

  @override
  void setupInterceptors(SocketInterceptors interceptors) {
    interceptors.add(SocketLogInterceptor());
  }
}

final socket = PriceSocket(
  ioAdapter: IoAdapterConfig(pins: {'example.com': {'sha256/...', 'sha256/...'}}),
);
final prices = socket.getResponseStream<Price>(
  filter: (r) => r.data.contains('"ch":"btc"'),
  converter: (r) => Price.fromJson(jsonDecode(r.data) as Map<String, dynamic>),
);
final sub = prices.listen(print);                 // subscribe first: the stream is hot
await socket.request(jsonEncode({'op': 'subscribe', 'ch': 'btc'})); // connects on first use
await sub.cancel();
await socket.close();                             // final
```

| Member | Notes |
|---|---|
| `SocketClient(String baseUrl, {IoAdapterConfig? ioAdapter, Backoff? backoff})` | calls `setupConfig`, then `setupInterceptors`; a malformed `ioAdapter` throws `ArgumentError`; default backoff is exponential from 500 ms, capped at 30 s |
| `connect()` | completes when connected; throws `SocketClientException` when every attempt failed |
| `request(String body)` | sends a text frame; while not connected it waits, starting a connection when idle, and bodies leave in call order; `onRequest` interceptors run as each body is sent; at most `SocketClient.maxQueuedRequests` (1000) callers wait, the next throws `StateError` |
| `close()` | final: cancels reconnects, closes the sink and subscription, clears `options.data`, completes the streams; later calls throw `StateError`; queued requests fail with `StateError` |
| `checkConnection()` | sends the text frame `ping` when connected, else connects |
| `state`, `connectionStates` | `SocketConnectionState` now, and every change (not replayed) |
| `getResponseStream<T>({filter, converter})`, `getRawStream({filter})` | text frames: `where(filter)` over a hot `PublishSubject`; `filter` optional |
| `binaryResponses` | `Stream<BinarySocketResponse>`: binary frames only; interceptors do not see them |
| `options`, `interceptors` | `options.data` is the last request body |

Removed in 3.0.0: `createChannel`, `closeChannel` (use `connect` and `close`), `isClose`, `setIsClose` (use `state`).

## Connection states

| State | Meaning | Next |
|---|---|---|
| `connecting` | first attempt of a fresh start | `connected`, `reconnecting`, `disconnecting`, `disconnected` |
| `connected` | fresh start reached the server | `reconnecting`, `disconnecting`, `disconnected` |
| `reconnecting` | backoff wait or an attempt after a failure; stays one state across the attempts of an outage | `reconnected`, `disconnecting`, `disconnected` |
| `reconnected` | a reconnect reached the server | `reconnecting`, `disconnecting`, `disconnected` |
| `disconnecting` | `close()` is shutting down | `disconnected` |
| `disconnected` | never started, retries exhausted, a non-retryable failure, or closed | `connecting` (not after `close()`) |

`connected` and `reconnected` go straight to `disconnected` when `retryLimit` is 0 or the cause is not retryable. `close()` from any state but `disconnected` passes through `disconnecting`.

- Any close or error the client did not start reconnects, a clean server close (code 1000) included. Attempt `n` waits `backoff.delay(n)`; `retryLimit` bounds the attempts per outage and resets on each connect, not on each frame.
- Every connect resends the last request body (or `options.data` set in `setupConfig`) unless requests are waiting.
- Interceptors get `SocketRetryException(retryCount:)` per scheduled attempt. When the limit runs out the state is `disconnected`, interceptors get `SocketClientException` (its `exception` is the cause, an `Object?`), the error is pushed into the response streams, and `connect()` and waiting requests throw it. The next `request` or `connect` starts a fresh connect with a fresh budget.
- A `CertificatePinningException`, a malformed URL, or a URL that is not `ws`/`wss` with a host, or a `connectTimeout` that is not positive, fails at once, with no retry.
- `SocketOptions.connectTimeout` (default 30 s) bounds each handshake; a slower one fails with `TimeoutException`, is aborted (its `HttpClient` is force-closed, a late socket is closed), and is retried. Set it in `setupConfig`.
- A throwing interceptor never stops the client: its error goes to the zone's uncaught-error handler (`runZonedGuarded` or `Zone.onError`).

## Pins and the web

`ioAdapter` builds the handshake's `HttpClient` the way `BaseHttpClient` does: pins, `proxy`, and `debugTrustAnyCertificate` apply; `maxResponseBytes` does not. A pin failure surfaces as `SocketClientException` whose `exception` is `CertificatePinningException`, and the state never reaches `connected`. Without `ioAdapter` the socket trusts the system store only. On the web `ioAdapter` is ignored: the browser gives no control over the handshake, and its certificate checks apply.

## Exceptions

- `SocketClientException({response, message, exception, stackTrace})`: base (`SocketException` before 2.4.0). In a file that also imports `dart:io`, an old `on SocketException` or `is SocketException` now matches `dart:io`'s class without any diagnostic; rename it to `SocketClientException`.
- `SocketRetryException({required retryCount, ...})`: one per scheduled reconnect; `retryCount` counts the attempts left, this one included.
- `SocketOperationNotFound({...})`: default message `'Operation not match'`; throw it from converters that receive an unknown frame.

## Interceptors

`SocketInterceptor` has `onRequest(SocketOptions)`, `onResponse(SocketResponse)`, `onError(SocketClientException, SocketOptions)`. `SocketInterceptors` behaves as a `List`. `SocketLogInterceptor({enabled, requestBody, responseBody, error, redactQueryParameters, logPrint})` prints chunked output, coloured when `ansiColorDisabled` is `false` (the class never writes it). The URL prints with the values of `redactQueryParameters` (default `defaultRedactedQueryParameters`) replaced; a JSON object or array frame prints with those keys redacted at any depth; any other frame prints its length only.

## `SocketBoundResource.asStream`

Turns a socket stream into `Stream<Result<Entity>>` with optional persistence.

```dart
// SocketResponse and the Result events are from dart_falmodel.
final results = SocketBoundResource.asStream<Price, SocketResponse>(
  createCallStream: () => socket.getRawStream(),
  processResponse: (r) => Price.fromJson(jsonDecode(r.data) as Map<String, dynamic>),
  whenSave: (p) => p != null,
  saveCallResult: (p) => db.save(p),
  error: (e, st) => logger.e(e, error: e, stackTrace: st),
);
```

Frames are processed one at a time, in source order: a slow `processResponse` or `saveCallResult` delays later frames. `processResponse` is required when `EntityType != ResponseType` (asserted). Any error thrown by the source, `processResponse`, `saveCallResult`, or the `error` callback becomes `Result.failure(e.toException())`. `log: true` prints debug lines.

## Models (`dart_falmodel`)

- `SocketOptions({uri = '', retryLimit = 3, protocol, data, connectTimeout = 30 s})`: mutable; `isSecure`, `hasRetry`, `copyWith` (`clearData: true` clears `data`; omitting `data` keeps it), `connectTimeout`.
- `SocketResponse({data: String, requestOptions, timestamp?})`, `SocketResponse.now(...)`, `ageInMilliseconds`.
- `JsonSocketResponse.fromString(jsonString:, requestOptions:)`: `getValue<T>(key)`, `getNestedValue<T>('a.b.c')`.
- `BinarySocketResponse.fromBase64(base64String:, requestOptions:)`: `sizeInBytes`, `toBase64()`.
- `BaseSocketRequestBody`: implement `toJson()`; `toJsonStr()` is provided. Pass `toJsonStr()` to `request`.
