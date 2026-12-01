# JSON-RPC 2.0

`package: dart_falconnect` (service), `dart_falmodel` (request, response, result, error models).

## Service

```dart
final rpc = DefaultJsonRpcService.fromHttpClient(
  DefaultHttpClient.instance,                // any BaseHttpClient
  jsonrpc: '2.0',
  baseUrl: 'https://api.example.com/rpc',    // optional; defaults to client.baseUrl
);
// or: DefaultJsonRpcService(dio, baseUrl: ..., jsonrpc: '2.0', errorLogger: ...)
```

Subclass `JsonRpcService` for custom behaviour; both constructors are `const`. `errorLogger` is Retrofit's `ParseErrorLogger`. `baseUrl` may be absolute or relative to `dio.options.baseUrl`.

## Result types (`dart_falmodel`)

`fromResultJson` must return a `JsonRpcResult`:

- `JsonRpcModelResult`: abstract with `toJson()`; make your Freezed result class implement it.
- `JsonRpcListResult<T>(List<T>)`, `JsonRpcIntResult(int)`, `JsonRpcRawResult(Map<String, dynamic>)`.
- `JsonRpcStringResult(String)`, `JsonRpcBoolResult(bool)`: concrete, const-constructible.

```dart
// JsonRpcModelResult is from dart_falmodel; @freezed is from freezed_annotation.
@freezed
abstract class BalanceResult with _$BalanceResult implements JsonRpcModelResult {
  const factory BalanceResult({required String amount}) = _BalanceResult;
  factory BalanceResult.fromJson(Map<String, dynamic> json) => _$BalanceResultFromJson(json);
}
```

## Single call

```dart
// JsonRpcResponse is from dart_falmodel.
final response = await rpc.request<BalanceResult>(
  method: 'wallet.balance',
  params: {'address': address},
  fromResultJson: BalanceResult.fromJson,
  // optional: path, jsonrpc, id, mockId, queryParameters, headers, extra
);
final balance = response.result;   // JsonRpcResponse<BalanceResult>: jsonrpc, id, result
// or: await rpc.request<BalanceResult>(...).unwrapResponse()
```

Semantics:

- `id` is an `int` or a `String` (`Object?`); when omitted a random `1..99999999` is sent. The response `id` is compared with the sent one as text (`7` matches `"7"`); a mismatch, or a result with no `id`, throws `StateError`. The response `jsonrpc` value is never checked.
- A server `error` object or `errors` list throws `JsonRpcErrorResponse(jsonrpc, id, errors: List<JsonRpcError>)`. An error answered with `"id": null` (a parse or invalid-request error) is mapped to the request sent, so `e.id` is that id.
- `JsonRpcError.fromJson` accepts a spec error object: an int or String `code` is stored as a String (`-32601` becomes `'-32601'`), the spec `message` fills `developerMessage`, and a missing or unknown `category` becomes `UNKNOWN`.
- An `id` that is not an `int` or a `String` throws `ArgumentError` in `request` and `batch`, before anything is sent. `JsonRpcError.data` keeps any JSON value the server sends (string, number, list, or map).
- `queryParameters` is copied, never changed: a `const` map works and the caller's map keeps its null entries.
- `errorLogger` also receives transport errors (`DioException`) from `request`, `notify`, and `batch`. Error `data` reaches `errorLogger` unredacted.
- A missing `result` throws `StateError` (use `notify` for fire-and-forget); a non-map `result` throws `StateError('Invalid result type')`.
- `mockId` is sent as `"mock"` when non-null.
- Transport failures surface as `DioException`; `.catchWhenError((e, st) => fallback)` resolves with a `JsonRpcResponse` carrying the request id, and returning `null` rethrows.

## Notification

```dart
await rpc.notify(method: 'session.ping', params: {'t': 1});   // no id; any response body is ignored, text included
rpc.notifySync(method: 'session.ping');                       // FutureOr<void>
```

## Batch

```dart
// BatchJsonRpcBody and BatchJsonRpcItem are from dart_falmodel.
final items = await rpc.batch('/rpc', bodyList: [
  BatchJsonRpcBody<BalanceResult>(
    id: 1, method: 'wallet.balance', params: {'address': a},
    fromResultJson: (j) => BalanceResult.fromJson(j!),
  ),
  BatchJsonRpcBody<BalanceResult>(
    id: 2, method: 'wallet.balance', params: {'address': b},
    fromResultJson: (j) => BalanceResult.fromJson(j!),
  ),
]);
for (final item in items) {   // List<BatchJsonRpcItem<dynamic>>
  item.resolve(
    success: (r) => print(r.result),
    failure: (e) => print(e.errors.first.code),
  );
}
```

Rules:

- Every item needs a `method` and an `id` (an `int` or a `String`), and ids must be unique (compared as text); otherwise `batch` throws `ArgumentError` before sending anything. Use `notify` for a notification.
- The result list has one item per `bodyList` entry, in the order sent, whatever the order of the answers.
- An item the server answers badly (a null or non-object `result`, a `fromResultJson` that throws, a null `fromResultJson`) becomes a `BatchJsonRpcFailure` for that item only, with category `UNKNOWN` and code `JsonRpcError.undecodableResponseCode` (`'UNDECODABLE_RESPONSE'`); the other items are kept.
- A request with no answer becomes a failure with code `JsonRpcError.noResponseCode` (`'NO_RESPONSE'`). An answer with a `null` id and an `error`, or one error object answering the whole batch, fails every request still unanswered with that error. A body that is not a list of answers fails every item with `undecodableResponseCode`. Every anomaly reaches `errorLogger` with the answer's type or keys, never its values.
- An answer whose id matches no pending request (unknown or repeated) is dropped and reported to `errorLogger`.
- `batch` sends each item as `{jsonrpc, id, method, params}` (`params` omitted when null) from the body's `jsonrpc` (nullable, no default: an item without one sends the service's `jsonrpc`, so a service built with `'Nonthawit'` sends `'Nonthawit'`), `id`, `method`, and `params`. `BatchJsonRpcBody.toJson()` (generated) still emits only `method` and `params`; `fromJson` reads them back, ignoring the envelope keys. The response `id` is matched against `BatchJsonRpcBody.id` to find `fromResultJson`.
- `BatchJsonRpcItem` members: `isSuccess`, `isFailure`, `responseOrNull`, `errorOrNull`, `resolve({success, failure})`, `map(transform)`. Concrete `BatchJsonRpcSuccess(response)` and `BatchJsonRpcFailure(error)` support `switch` patterns.

## Error handling

```dart
// JsonRpcErrorResponse, JsonRpcError, and JsonRpcErrorCategory are from dart_falmodel.
try {
  await rpc.request<BalanceResult>(method: 'wallet.balance', fromResultJson: BalanceResult.fromJson);
} on JsonRpcErrorResponse catch (e) {
  final first = e.errors.first;   // JsonRpcError: category, code, userMessage, developerMessage, data
  if (first.category == JsonRpcErrorCategory.INVALID_REQUEST_ERROR) { /* ... */ }
} on DioException catch (e) {
  final ex = e.toException();     // NetworkException subtype by status code
}
```

Server side: throw a `CommonException` subclass and convert with `toJsonRpcError()` (the skill shipped for `dart_falmodel` documents both). `JsonRpcError` factories: `.invalidRequest`, `.invalidParams`, `.internal`, `.external`, `.methodNotImplement`. `JsonRpcErrorResponse.single(jsonrpc:, id:, error:)` wraps one error. `JsonRpcRequest` (Freezed: `jsonrpc`, `method`, `params`, `id` as `int` or `String`) models an inbound request. `JsonRpcResponse.id` and `JsonRpcErrorResponse.id` are `Object?`: `null` only on an error the server could not tie to a request.
