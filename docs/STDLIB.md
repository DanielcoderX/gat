---
layout: default
title: Standard Library
nav_order: 5
description: "Reference documentation for the Gat Standard Library modules."
permalink: /STDLIB.html
---

# Gat Standard Library Reference (`std/`)

Comprehensive documentation of all built-in modules in the Gat Standard Library.

---

## Table of Contents
1. [`std/option.gat` - Option Type & Combinators](#1-stdoptiongat---option-type--combinators)
2. [`std/result.gat` - Result Type & Error Handling](#2-stdresultgat---result-type--error-handling)
3. [`std/str.gat` - String, Formatted Output & StringBuilder](#3-stdstrgat---string-formatted-output--stringbuilder)
4. [`std/io.gat` - Input & Output](#4-stdiogat---input--output)
5. [`std/fs.gat` - File System Operations](#5-stdfsgat---file-system-operations)
6. [`std/math.gat` - Mathematical Functions](#6-stdmathgat---mathematical-functions)
7. [`std/process.gat` - Process & OS Utilities](#7-stdprocessgat---process--os-utilities)
8. [`std/net.gat` - Sockets & TCP Networking](#8-stdnetgat---sockets--tcp-networking)
9. [`std/json.gat` - JSON Parser, Serializer & Data Types](#9-stdjsongat---json-parser-serializer--data-types)
10. [`std/http.gat` - HTTP 1.1 Client, Server & JSON Router](#10-stdhttpgat---http-11-client-server--json-router)
11. [`std/crypto.gat` - Cryptography, Hashing & Base64](#11-stdcryptogat---cryptography-hashing--base64)
12. [`std/event.gat` - Asynchronous Event Loop & Polling](#12-stdeventgat---asynchronous-event-loop--polling)
13. [`std/tls.gat` - Transport Layer Security & HTTPS Client](#13-stdtlsgat---transport-layer-security--https-client)
14. [`std/vec.gat` - Dynamic Arrays (`Vector` & Generic `Vec<T>`)](#14-stdvecgat---dynamic-arrays-vector--generic-vect)
15. [`std/map.gat` - Hash Maps (`Map` & Generic `HashMap<K, V>`)](#15-stdmapgat---hash-maps-map--generic-hashmapk-v)
16. [`std/dns.gat` - Pure-Gat RFC 1035 DNS Resolver](#16-stddnsgat---pure-gat-rfc-1035-dns-resolver)
17. [`std/ca.gat` - OS Root CA Trust Store & X.509 Chain Verification](#17-stdcagat---os-root-ca-trust-store--x509-chain-verification)
18. [`std/async.gat` - Unified Async TCP Reactor (`kqueue` / `epoll` / `IOCP`)](#18-stdasyncgat---unified-async-tcp-reactor-kqueue--epoll--iocp)

---

## 1. `std/option.gat` - Option Type & Combinators

Import: `import "std/option.gat";`

```gat
enum Option<T> {
    None,
    Some(T)
}
```

### Functions

#### `option_some<T>(val: T) -> Option<T>`
Wraps `val` into `Option.Some(val)`.

#### `option_none<T>() -> Option<T>`
Returns `Option.None`.

#### `option_is_some<T>(opt: Option<T>) -> bool`
Returns `true` if `opt` is `Option.Some`.

#### `option_is_none<T>(opt: Option<T>) -> bool`
Returns `true` if `opt` is `Option.None`.

#### `option_unwrap<T>(opt: Option<T>) -> T`
Returns the wrapped value if `Some`, panics and aborts process if `None`.

#### `option_unwrap_or<T>(opt: Option<T>, default_val: T) -> T`
Returns the wrapped value if `Some`, otherwise returns `default_val`.

#### `option_map<T, U>(opt: Option<T>, f: fn(T) -> U) -> Option<U>`
Maps `Option.Some(v)` via `f(v)` or preserves `Option.None`.

#### `option_expect<T>(opt: Option<T>, msg: string) -> T`
Unwraps `Option.Some(v)` or prints `msg` and exits with code 1.

#### `option_and_then<T, U>(opt: Option<T>, f: fn(T) -> Option<U>) -> Option<U>`
Chains fallible/optional computations on `Option.Some(v)`.

---

## 2. `std/result.gat` - Result Type & Error Handling

Import: `import "std/result.gat";`

```gat
enum Result<T, E> {
    Ok(T),
    Err(E)
}
```

### Functions

#### `result_ok<T, E>(val: T) -> Result<T, E>`
Constructs a successful `Result.Ok(val)`.

#### `result_err<T, E>(err: E) -> Result<T, E>`
Constructs an erroneous `Result.Err(err)`.

#### `result_is_ok<T, E>(res: Result<T, E>) -> bool`
Returns `true` if `res` is `Result.Ok`.

#### `result_is_err<T, E>(res: Result<T, E>) -> bool`
Returns `true` if `res` is `Result.Err`.

#### `result_unwrap<T, E>(res: Result<T, E>) -> T`
Unwraps the `Ok` value; panics and aborts process if `Err`.

#### `result_unwrap_or<T, E>(res: Result<T, E>, default_val: T) -> T`
Unwraps the `Ok` value, or returns `default_val` on `Err`.

#### `result_unwrap_err<T, E>(res: Result<T, E>) -> E`
Unwraps the `Err` payload; panics if called on `Result.Ok`.

#### `result_map<T, E, U>(res: Result<T, E>, f: fn(T) -> U) -> Result<U, E>`
Transforms `Result.Ok(v)` via `f(v)` while preserving `Result.Err(e)`.

#### `result_expect<T, E>(res: Result<T, E>, msg: string) -> T`
Unwraps `Result.Ok(v)` or prints `msg` and exits with code 1.

#### `result_map_err<T, E, F>(res: Result<T, E>, f: fn(E) -> F) -> Result<T, F>`
Transforms `Result.Err(e)` via `f(e)` while preserving `Result.Ok(v)`.

#### `result_and_then<T, E, U>(res: Result<T, E>, f: fn(T) -> Result<U, E>) -> Result<U, E>`
Monadic bind across `Result<T, E>` computations.

---

## 3. `std/str.gat` - String, Formatted Output & StringBuilder

Import: `import "std/str.gat";`

### Functions

#### `str_parse_int(s: string) -> Result<i64, string>`
Parses a decimal integer from string `s`. Returns `Result.Ok(i64)` on success, or `Result.Err("description")` on non-digit / invalid characters.

#### `format1(fmt: string, a: string) -> string`
#### `format2(fmt: string, a: string, b: string) -> string`
#### `format3(fmt: string, a: string, b: string, c: string) -> string`
#### `format4(fmt: string, a: string, b: string, c: string, d: string) -> string`
Positional `{}` placeholder substitution into `fmt`.

#### `str_sub(s: string, start: i64, len: i64) -> string`
Extracts a substring starting at index `start` with length `len`.

#### `str_trim(s: string) -> string`
Removes leading and trailing ASCII whitespace characters.

#### `str_index_of(s: string, sub: string) -> i64`
Returns 0-based index of first occurrence of `sub`, or `-1` if not found.

#### `str_starts_with(s: string, prefix: string) -> bool`
Returns `true` if `s` begins with `prefix`.

#### `str_ends_with(s: string, suffix: string) -> bool`
Returns `true` if `s` ends with `suffix`.

#### `str_find(s: string, sub: string) -> i64` / `str_contains(s: string, sub: string) -> bool`
Substring search returning 0-based byte offset (`-1` if missing) or boolean presence.

#### `str_to_lower(s: string) -> string`
Returns an ASCII-lowercased copy of `s`.

### StringBuilder

#### `sb_new(capacity: i64) -> StringBuilder`
Initializes a new growable string buffer.

#### `sb_append(sb: StringBuilder, s: string)`
Appends string `s` to the builder buffer.

#### `sb_append_char(sb: StringBuilder, ch: i64)`
Appends ASCII character `ch` to the builder buffer.

#### `sb_append_int(sb: StringBuilder, n: i64)`
Formats and appends integer `n` to the builder buffer.

#### `sb_to_string(sb: StringBuilder) -> string`
Constructs and returns an immutable `string` from the buffer contents.

#### `sb_clear(sb: StringBuilder)`
Resets the builder length to 0 while keeping capacity.

### UTF-8 Strings (`Utf8String`)

* `utf8_seq_len(lead_byte: i64) -> i64` - Expected UTF-8 byte sequence length (`1..4`).
* `utf8_is_valid(s: string) -> bool` - Validates UTF-8 encoding of `s`.
* `utf8_char_count(s: string) -> i64` - Counts Unicode scalar codepoints.
* `utf8_decode_at(s: string, byte_pos: i64) -> i64` - Decodes codepoint at byte offset.
* `utf8_encode_char(cp: i64) -> string` - Encodes a Unicode codepoint into a UTF-8 `string`.
* `utf8_slice_chars(s: string, start_char: i64, char_count: i64) -> string` - Codepoint-indexed substring slice.
* `utf8_from(s: string) -> Utf8String` - Wraps `s` in `Utf8String` with `.is_valid()`, `.char_len()`, `.byte_len()`, `.slice(start, count)`, and `.as_str()`.

---

## 4. `std/io.gat` - Input & Output

Import: `import "std/io.gat";`

### Functions

#### `io_read_text(path: string) -> Result<string, string>`
Reads full file contents into a `Result.Ok(string)` or `Result.Err(string)`.

#### `io_write_text(path: string, content: string) -> Result<i64, string>`
Writes string `content` to file `path`. Returns bytes written on success.

#### `io_append_text(path: string, content: string) -> Result<i64, string>`
Appends string `content` to file `path`.

#### `io_path_combine(dir: string, file: string) -> string`
#### `io_path_ext(path: string) -> string`
#### `io_path_filename(path: string) -> string`

---

## 5. `std/fs.gat` - File System Operations

Import: `import "std/fs.gat";`

### Functions

#### `fs_exists(path: string) -> bool`
Checks whether a file exists at the given path.

#### `fs_read_all(path: string) -> Result<string, string>`
Reads entire file contents into `Result.Ok(string)` or `Result.Err(string)` on failure.

#### `fs_write_all(path: string, content: string) -> Result<i64, string>`
Writes text content to destination file. Returns `Result.Ok(bytes_written)` or `Result.Err(string)`.

#### `fs_file_size(path: string) -> i64`
Returns the file size in bytes.

#### `fs_delete_file(path: string) -> bool`
Deletes specified file from disk.

#### `fs_temp_dir() -> string`
Returns system temporary directory path.

---

## 6. `std/math.gat` - Mathematical Functions

Import: `import "std/math.gat";`

### Functions

#### `math_abs(x: i64) -> i64`
Computes absolute value of `x`.

#### `math_min(a: i64, b: i64) -> i64`
Returns the smaller of two integers.

#### `math_max(a: i64, b: i64) -> i64`
Returns the larger of two integers.

#### `math_clamp(x: i64, min_v: i64, max_v: i64) -> i64`
Clamps `x` within inclusive range `[min_v, max_v]`.

#### `math_pow(base: i64, exp: i64) -> i64`
Computes integer exponentiation (`base ^ exp`) in $O(\log n)$ using binary exponentiation.

#### `math_sqrt(x: i64) -> i64`
Computes integer square root ($\lfloor\sqrt{x}\rfloor$) using Newton-Raphson method.

---

## 7. `std/process.gat` - Process & OS Utilities

Import: `import "std/process.gat";`

### Functions

#### `proc_exec(cmd: string) -> i64`
Spawns and executes a command line synchronously via the operating system process manager and returns the child exit code.

#### `proc_get_pid() -> i64`
Returns current process identifier (PID).

#### `proc_sleep(ms: i64)`
Suspends process execution for `ms` milliseconds.

#### `proc_exit(code: i64)`
Terminates the calling process with exit code `code`.

---

## 8. `std/net.gat` - Sockets & TCP Networking

Import: `import "std/net.gat";`

Provides cross-platform socket primitives and high-level TCP abstractions powered by direct kernel syscalls on Linux x86-64 and ARM64 (`sys_socket`, `sys_connect`, `sys_bind`, `sys_listen`, `sys_accept`, `sys_sendto`, `sys_recvfrom`, `sys_close`), direct Darwin syscalls on macOS ARM64, and dynamic Winsock (`ws2_32.dll`) resolution on Windows.

### Classes

#### `class TcpStream`
Manages an active client or inbound connection socket. Automatically invokes `net_close` on deallocation (`deinit`).
* Field `fd: i64` - OS file descriptor or socket handle.

#### `class TcpListener`
Manages a listening TCP server socket. Automatically invokes `net_close` on deallocation (`deinit`).
* Field `fd: i64` - OS server socket handle.

### High-Level TCP Functions

#### `tcp_connect(ip: string, port: i64) -> TcpStream`
Connects to remote IPv4 host `ip` on `port`. Returns an owning `TcpStream` on success, or `nil` on failure.

#### `tcp_connect_result(host: string, port: i64) -> Result<TcpStream, string>`
`Result`-returning variant of `tcp_connect` designed for `?` error propagation.

#### `tcp_listen(ip: string, port: i64) -> TcpListener`
Binds to IPv4 host `ip` on `port` and starts listening for connections with a backlog queue of 128. If `ip` is `""` or `"0.0.0.0"`, binds to all interfaces (`INADDR_ANY`). Returns `TcpListener` on success, or `nil` on failure.

#### `tcp_listen_result(ip: string, port: i64) -> Result<TcpListener, string>`
`Result`-returning variant of `tcp_listen` designed for `?` error propagation.

#### `tcp_accept(listener: TcpListener) -> TcpStream`
Accepts the next incoming connection from `listener`. Returns a new `TcpStream` for bidirectional communication, or `nil` on error.

#### `tcp_accept_raw(listener: TcpListener) -> i64`
Accepts the next incoming connection from `listener` and returns the raw integer OS file descriptor/socket handle (`i64`). Safe for cross-thread boundary handoff in concurrent worker architectures.

#### `tcp_send(stream: TcpStream, text: string) -> i64`
Sends string `text` across `stream`. Returns number of bytes sent or negative error code.

#### `tcp_recv(stream: TcpStream, max_len: i64) -> string`
Receives up to `max_len` bytes from `stream` into a newly allocated string. Returns received string, or empty string `""` on EOF or failure.

#### `tcp_close(stream: TcpStream)`
Explicitly closes client stream before scope exit.

#### `tcp_listener_close(listener: TcpListener)`
Explicitly closes server listener socket.

### Low-Level Socket Intrinsics

* `net_af_inet() -> i64` - Returns IPv4 address family constant (`AF_INET = 2`).
* `net_sock_stream() -> i64` - Returns stream socket type (`SOCK_STREAM = 1`).
* `net_sock_dgram() -> i64` - Returns datagram socket type (`SOCK_DGRAM = 2`).
* `net_ipproto_tcp() -> i64` - Returns TCP protocol constant (`IPPROTO_TCP = 6`).
* `net_ipproto_udp() -> i64` - Returns UDP protocol constant (`IPPROTO_UDP = 17`).
* `net_socket(domain: i64, kind: i64, proto: i64) -> i64` - Allocates OS socket.
* `net_close(fd: i64) -> i64` - Closes OS socket.

---

## 9. `std/json.gat` - JSON Parser, Serializer & Data Types

Import: `import "std/json.gat";`

RFC 8259 compliant JSON parser, serializer, and data model. Provides dynamic DOM manipulation, compact and indented pretty-printing, and streaming struct/class serialization.

```gat
enum JsonValue {
    Null,
    Bool(bool),
    Number(i64),
    Float(f64),
    String(string),
    Array(Vector<JsonValue>),
    Object(JsonObject)
}
```

### Value Constructors

* `json_null() -> JsonValue` - Returns JSON `null`.
* `json_bool(b: bool) -> JsonValue` - Returns JSON boolean (`true` or `false`).
* `json_number(n: i64) -> JsonValue` - Returns JSON integer/number.
* `json_float(f: f64) -> JsonValue` - Returns JSON `f64` floating-point number.
* `json_string(s: string) -> JsonValue` - Returns JSON string.
* `json_array() -> JsonValue` - Returns a new empty JSON array.
* `json_object() -> JsonValue` - Returns a new empty JSON key-value object.

### Type Query & Extraction

* `json_is_null(v: JsonValue) -> bool`
* `json_is_bool(v: JsonValue) -> bool`
* `json_is_number(v: JsonValue) -> bool`
* `json_is_string(v: JsonValue) -> bool`
* `json_is_array(v: JsonValue) -> bool`
* `json_is_object(v: JsonValue) -> bool`
* `json_as_bool(v: JsonValue) -> bool`
* `json_as_int(v: JsonValue) -> i64`
* `json_as_f64(v: JsonValue) -> f64` (supports integer, decimal, and scientific-notation JSON numbers)
* `json_as_string(v: JsonValue) -> string`
* `json_as_array(v: JsonValue) -> Vector<JsonValue>`
* `json_as_object(v: JsonValue) -> JsonObject`

### Array Operations

* `json_arr_len(v: JsonValue) -> i64` - Returns number of elements in array.
* `json_arr_get(v: JsonValue, idx: i64) -> JsonValue` - Gets element at index or `nil`.
* `json_arr_set(v: JsonValue, idx: i64, item: JsonValue)` - Updates element at index.
* `json_arr_set_str(v: JsonValue, idx: i64, s: string)` - Sets string at index.
* `json_arr_set_int(v: JsonValue, idx: i64, n: i64)` - Sets integer at index.
* `json_arr_set_bool(v: JsonValue, idx: i64, b: bool)` - Sets boolean at index.
* `json_arr_push(v: JsonValue, item: JsonValue)` - Appends value.
* `json_arr_push_str(v: JsonValue, s: string)` - Appends string.
* `json_arr_push_int(v: JsonValue, n: i64)` - Appends number.
* `json_arr_push_bool(v: JsonValue, b: bool)` - Appends boolean.
* `json_arr_remove_at(v: JsonValue, idx: i64) -> JsonValue` - Removes and returns element at index.

### Object Operations

* `json_set(v: JsonValue, key: string, val: JsonValue)` - Sets key-value pair.
* `json_set_str(v: JsonValue, key: string, s: string)` - Sets string field.
* `json_set_int(v: JsonValue, key: string, n: i64)` - Sets integer field.
* `json_set_bool(v: JsonValue, key: string, b: bool)` - Sets boolean field.
* `json_set_null(v: JsonValue, key: string)` - Sets field to `null`.
* `json_remove(v: JsonValue, key: string) -> bool` - Removes field from object.
* `json_get(v: JsonValue, key: string) -> JsonValue` - Retrieves field or `nil`.
* `json_get_str(v: JsonValue, key: string, default_val: string) -> string`
* `json_get_int(v: JsonValue, key: string, default_val: i64) -> i64`
* `json_get_bool(v: JsonValue, key: string, default_val: bool) -> bool`
* `json_get_arr(v: JsonValue, key: string) -> Vector`
* `json_get_obj(v: JsonValue, key: string) -> JsonObject`
* `json_has(v: JsonValue, key: string) -> bool` - Checks if key exists.

### Hierarchical Path Navigation & Editing

Easily read and modify deeply nested structures using dot notation (e.g., `"server.database.port"` or `"items.0.name"`):

* `json_get_path(v: JsonValue, path: string) -> JsonValue`
* `json_get_path_str(v: JsonValue, path: string, default_val: string) -> string`
* `json_get_path_int(v: JsonValue, path: string, default_val: i64) -> i64`
* `json_get_path_bool(v: JsonValue, path: string, default_val: bool) -> bool`
* `json_set_path(root: JsonValue, path: string, val: JsonValue) -> bool`
* `json_set_path_str(root: JsonValue, path: string, s: string) -> bool`
* `json_set_path_int(root: JsonValue, path: string, n: i64) -> bool`
* `json_set_path_bool(root: JsonValue, path: string, b: bool) -> bool`

### File I/O & In-Place File Editing

Load, inspect, modify, and persist JSON documents directly on disk:

#### `json_read_file(path: string) -> Result<JsonValue, string>`
Reads a JSON file from disk and parses it. Returns `Result.Ok(val)` on success or `Result.Err(msg)` on file I/O or syntax error.

#### `json_write_file(path: string, v: JsonValue) -> Result<bool, string>`
Writes a `JsonValue` tree to a file in compact format.

#### `json_write_file_pretty(path: string, v: JsonValue, indent_size: i64) -> Result<bool, string>`
Writes a formatted, indented JSON file with a trailing newline.

#### Example: Read, Edit, and Save a Config File

```gat
import "std/json.gat";
import "std/result.gat";

fn update_server_config(config_path: string) -> bool {
    // 1. Read JSON file from disk
    let res = json_read_file(config_path);
    if result_is_err(res) {
        print("Failed to read config: ", result_unwrap_err(res), "\n");
        return false;
    }
    let config = result_unwrap(res);

    // 2. Modify values using direct mutators or dot paths
    json_set_int(config, "port", 8080);
    json_set_path_str(config, "database.host", "db.internal");
    json_set_path_int(config, "database.pool_size", 32);

    // 3. Save modified JSON back to disk
    let save_res = json_write_file_pretty(config_path, config, 2);
    if result_is_err(save_res) {
        print("Failed to save config: ", result_unwrap_err(save_res), "\n");
        return false;
    }

    return true;
}
```

### Parsing & Serialization

#### `json_parse(input: string) -> Result<JsonValue, string>`
Parses a JSON string into an owning `JsonValue` tree. Returns `Result.Ok(val)` on success, or `Result.Err(msg)` with exact line and column diagnostics on syntax errors.

#### `json_stringify(v: JsonValue) -> string`
Serializes a `JsonValue` tree into a compact JSON string without extra whitespace.

#### `json_stringify_pretty(v: JsonValue, indent_size: i64) -> string`
Serializes a `JsonValue` tree into formatted, indented, human-readable JSON.

### Streaming Struct Serializer (`JsonSerializer`)

For high-performance serialization of custom structs and classes:

```gat
struct JsonSerializer { ... }

fn user_to_json(u: User) -> string {
    let ser = json_ser_new();
    json_ser_begin_object(ser);
    json_ser_kv_int(ser, "id", u.id);
    json_ser_kv_string(ser, "name", u.name);
    json_ser_kv_bool(ser, "active", u.active);
    json_ser_end_object(ser);
    return json_ser_finish(ser);
}
```

* `json_ser_new() -> JsonSerializer`
* `json_ser_begin_object(ser: JsonSerializer)`
* `json_ser_end_object(ser: JsonSerializer)`
* `json_ser_begin_array(ser: JsonSerializer)`
* `json_ser_end_array(ser: JsonSerializer)`
* `json_ser_key(ser: JsonSerializer, key: string)`
* `json_ser_string(ser: JsonSerializer, val: string)`
* `json_ser_int(ser: JsonSerializer, val: i64)`
* `json_ser_bool(ser: JsonSerializer, val: bool)`
* `json_ser_null(ser: JsonSerializer)`
* `json_ser_kv_string(ser: JsonSerializer, key: string, val: string)`
* `json_ser_kv_int(ser: JsonSerializer, key: string, val: i64)`
* `json_ser_kv_bool(ser: JsonSerializer, key: string, val: bool)`
* `json_ser_kv_null(ser: JsonSerializer, key: string)`
* `json_ser_finish(ser: JsonSerializer) -> string`

---

## 10. `std/http.gat` - HTTP 1.1 Client, Server & JSON Router

Import: `import "std/http.gat";`

Native HTTP 1.1 implementation providing request/response wire parsing, case-insensitive headers, route dispatching, REST API integration with `std/json.gat`, and HTTP client requests.

### Header Management

* `http_headers_new() -> HttpHeaders` - Creates a new empty header collection.
* `http_headers_set(h: HttpHeaders, name: string, val: string)` - Sets a header (case-insensitive lookup, original casing preserved).
* `http_headers_get(h: HttpHeaders, name: string, default_val: string) -> string` - Retrieves a header value.
* `http_headers_has(h: HttpHeaders, name: string) -> bool` - Checks if header is present.
* `http_headers_len(h: HttpHeaders) -> i64` - Returns number of headers.
* `http_headers_name_at(h: HttpHeaders, idx: i64) -> string` - Returns original header name at index.

### Request & Response Models

#### `HttpRequest`
* `req.method: string` - HTTP method in uppercase (`"GET"`, `"POST"`, etc.)
* `req.path: string` - Normalized request path (e.g. `"/api/v1/users"`)
* `req.query: string` - Query string if present (`"filter=active"`)
* `req.version: string` - HTTP version (`"HTTP/1.1"`)
* `req.headers: HttpHeaders` - Request headers
* `req.body: string` - Raw request body payload
* `http_req_json(req: HttpRequest) -> Result<JsonValue, string>` - Parses request body as JSON

#### `HttpResponse`
* `res.status_code: i64` - HTTP status code (`200`, `201`, `400`, `404`, `500`)
* `res.status_text: string` - Status phrase (`"OK"`, `"Not Found"`, etc.)
* `res.headers: HttpHeaders` - Response headers
* `res.body: string` - Response body string
* `http_resp_json_parsed(res: HttpResponse) -> Result<JsonValue, string>` - Parses response body as JSON

### Response Helpers

* `http_resp_ok(body: string) -> HttpResponse` - Returns 200 OK with plain text body.
* `http_resp_json(status_code: i64, val: JsonValue) -> HttpResponse` - Returns JSON response with `Content-Type: application/json`.
* `http_resp_text(status_code: i64, body: string) -> HttpResponse` - Returns formatted status and text body.
* `http_resp_not_found() -> HttpResponse` - Returns standard 404 Not Found response.
* `http_resp_bad_request(err_msg: string) -> HttpResponse` - Returns 400 Bad Request response.

### HTTP Client

* `http_get(url: string) -> Result<HttpResponse, string>` - Executes HTTP GET request.
* `http_post_json(url: string, payload: JsonValue) -> Result<HttpResponse, string>` - Sends JSON payload via HTTP POST.
* `http_post_text(url: string, body: string, content_type: string) -> Result<HttpResponse, string>` - Sends raw body with custom content type.
* `http_request(method: string, url: string, headers: HttpHeaders, body: string) -> Result<HttpResponse, string>` - Full request dispatcher.

### HTTP Router & Server

```gat
import "std/http.gat";
import "std/json.gat";

fn handle_status(req: HttpRequest) -> HttpResponse {
    let obj = json_object();
    json_set_str(obj, "status", "healthy");
    return http_resp_json(200, obj);
}

fn handle_echo(req: HttpRequest) -> HttpResponse {
    let parse_res = http_req_json(req);
    if result_is_err(parse_res) {
        return http_resp_bad_request("invalid JSON body");
    }
    let body = result_unwrap(parse_res);
    return http_resp_json(200, body);
}

fn main() -> i64 {
    let router = http_router_new();
    http_router_get(router, "/api/status", handle_status);
    http_router_post(router, "/api/echo", handle_echo);

    let server_res = http_server_bind("127.0.0.1", 8080, router);
    if result_is_err(server_res) {
        print("Failed to bind server\n");
        return 1;
    }
    let server = result_unwrap(server_res);
    print("Server running on http://127.0.0.1:8080\n");

    while server.is_running {
        http_server_handle_one(server);
    }
    http_server_stop(server);
    return 0;
}
```

* `http_router_new() -> HttpRouter` - Creates a new router.
* `http_router_get(r: HttpRouter, path: string, handler: fn(HttpRequest) -> HttpResponse)`
* `http_router_post(r: HttpRouter, path: string, handler: fn(HttpRequest) -> HttpResponse)`
* `http_router_put(r: HttpRouter, path: string, handler: fn(HttpRequest) -> HttpResponse)`
* `http_router_delete(r: HttpRouter, path: string, handler: fn(HttpRequest) -> HttpResponse)`
* `http_server_bind(ip: string, port: i64, router: HttpRouter) -> Result<HttpServer, string>`
* `http_server_handle_one(server: HttpServer) -> bool` - Processes a single incoming connection synchronously.
* `http_server_handle_one_concurrent(server: HttpServer, active_tracker: raw i64, max_concurrent: i64) -> bool` - Accepts a connection and delegates handling to a background thread via raw socket fd handoff. Throttles at `max_concurrent` active connections.
* `http_server_stop(server: HttpServer)` - Shuts down listener.
 
---
 
## 11. `std/crypto.gat` - Cryptography, Hashing & Base64
 
Import: `import "std/crypto.gat";`
 
### Base64 Encoding & Decoding
 
```gat
import "std/crypto.gat";

let plain = "Hello, Gat!";
let encoded = base64_encode(plain); // "SGVsbG8sIEdhdCE="
let decoded = base64_decode(encoded); // "Hello, Gat!"
```
 
* `base64_encode(input: string) -> string` - Encodes input string to standard Base64 representation.
* `base64_decode(input: string) -> string` - Decodes valid Base64 string back to plain text.
 
### Cryptographic Hashing
 
* `sha256_hex(data: string) -> string` - Computes SHA-256 digest returning a 64-character lowercase hex string.
* `hmac_sha256_hex(key: string, message: string) -> string` - Computes HMAC-SHA256 authenticated message hash.
 
---
 
## 12. `std/event.gat` - Asynchronous Event Loop & Polling
 
Import: `import "std/event.gat";`
 
Single-threaded non-blocking event loop abstraction for timers, async coroutines, and socket readiness backed by native OS multiplexing (`kqueue` on macOS, `epoll` on Linux, `WSAPoll` on Windows).
 
```gat
import "std/event.gat";

let loop = event_loop_new();
let timer_id = event_add_timer(loop, 50); // Fire after 50ms
let total = event_loop_run(loop);
```
 
* `event_loop_new() -> EventLoop` - Allocates and initializes a new event loop.
* `event_add_timer(loop: EventLoop, delay_ms: i64) -> i64` - Schedules a timer event to fire after `delay_ms` milliseconds.
* `event_add_read(loop: EventLoop, fd: i64) -> i64` - Registers socket descriptor for non-blocking read readiness probing.
* `event_loop_step(loop: EventLoop) -> i64` - Advances loop by one tick and returns number of events handled.
* `event_loop_run(loop: EventLoop) -> i64` - Drives event loop until all pending tasks have completed.
* `event_loop_stop(loop: EventLoop)` - Stops event loop execution.

---

## 13. `std/tls.gat` - Transport Layer Security & HTTPS Client

Import: `import "std/tls.gat";`

Pure-Gat TLS 1.3 (RFC 8446) client implementation over TCP featuring X25519 key exchange, HKDF-SHA256 key schedule, ChaCha20-Poly1305 AEAD encryption/decryption, OS CSPRNG (`crypto_random_bytes`), SNI, automatic pure-Gat DNS resolution (`std/dns.gat`), OS root CA trust store verification (`std/ca.gat`), and explicit X.509 Ed25519 certificate + SAN/CN verification (`tls_connect_with_ca`), powering `std/http.gat` `https_get()`.

```gat
import "std/tls.gat";
import "std/http.gat";

// High-level HTTPS request
let res = https_get("https://gat-lang.org/api/v1");

// Low-level TLS Stream
let stream = tls_connect("gat-lang.org", 443);
tls_send(stream, "GET / HTTP/1.1\r\nHost: gat-lang.org\r\n\r\n");
let reply = tls_recv(stream, 4096);
tls_close(stream);
```

* `tls_connect(host: string, port: i64) -> TlsStream` - Resolves `host` via `std/dns.gat`, connects TCP, loads OS CA certificates via `std/ca.gat`, and completes TLS 1.3 handshake.
* `tls_connect_result(host: string, port: i64) -> Result<TlsStream, string>` - `Result`-returning variant for `?` error propagation.
* `tls_connect_with_ca(host: string, port: i64, ca_pubkey32: raw i8) -> TlsStream` - Connects and verifies against a pinned 32-byte Ed25519 CA public key.
* `tls_send(stream: TlsStream, data: string) -> i64` - Frames data in a TLS Application Data record (ContentType 23) and transmits over socket.
* `tls_recv(stream: TlsStream, max_len: i64) -> string` - Reads and decrypts/unwraps application data from TLS stream.
* `tls_close(stream: TlsStream)` - Sends TLS CloseNotify alert and cleanly shuts down TCP socket.
* `https_get(url: string) -> Result<HttpResponse, string>` - Convenience HTTP GET function with automatic TLS negotiation when URL scheme is `https://`.

---

## 14. `std/vec.gat` - Dynamic Arrays (`Vector` & Generic `Vec<T>`)

Import: `import "std/vec.gat";`

Provides both untyped `Vector` (`vec_new`, `vec_push`, `vec_get`, `vec_set`, `vec_pop`, `vec_remove_at`, `vec_len`, `vec_clear`) and generic type-safe `Vec<T>`:

* `vec_with_capacity<T>(initial_cap: i64) -> Vec<T>` - Allocates a typed dynamic array.
* `v.len() -> i64` / `v.capacity() -> i64`
* `v.push(item: T)` - Appends `item`, growing capacity automatically.
* `v.get(index: i64) -> Option<T>` - Bounds-checked element lookup.
* `v.set(index: i64, val: T) -> bool` - Bounds-checked element update.
* `v.pop() -> Option<T>` - Removes and returns the last element, or `Option.None`.
* `v.clear()` - Resets length to 0.

---

## 15. `std/map.gat` - Hash Maps (`Map` & Generic `HashMap<K, V>`)

Import: `import "std/map.gat";`

Provides string-keyed `Map` (`map_new`, `map_put`, `map_get`, `map_has`, `map_len`, `map_remove`) and generic open-addressing/bucketed `HashMap<K, V>` with automatic rehashing:

* `hashmap_new<K, V>(hash_fn: fn(K) -> i64, eq_fn: fn(K, K) -> bool) -> HashMap<K, V>`
* `hashmap_str<V>() -> HashMap<string, V>` - Preconfigured string-keyed `HashMap`.
* `hashmap_i64<V>() -> HashMap<i64, V>` - Preconfigured integer-keyed `HashMap`.
* `hm.len() -> i64`
* `hm.insert(key: K, val: V)`
* `hm.get(key: K) -> Option<V>`
* `hm.contains(key: K) -> bool`
* `hm.remove(key: K) -> Option<V>`

---

## 16. `std/dns.gat` - Pure-Gat RFC 1035 DNS Resolver

Import: `import "std/dns.gat";`

Zero-libc UDP DNS A-record resolver reading `/etc/resolv.conf` (with public resolver fallback on Windows/unconfigured hosts):

* `dns_resolve(host: string) -> Result<string, string>` - Resolves `host` (or passes through IPv4 literals) to a dotted-quad IPv4 string.
* `dns_query_server(host: string, server_ip: string) -> Result<string, string>` - Queries a specific DNS server IP over UDP port 53.
* `dns_is_ipv4_literal(host: string) -> bool` - Checks whether `host` is already an IPv4 address literal.

---

## 17. `std/ca.gat` - OS Root CA Trust Store & X.509 Chain Verification

Import: `import "std/ca.gat";`

Discovers and parses system PEM root CA bundles across Linux (`/etc/ssl/certs/ca-certificates.crt`, etc.), macOS (`/etc/ssl/cert.pem`), and Windows (`certutil`/system bundle paths) and verifies X.509 ECDSA P-256 (`SHA-256`), RSA (`PKCS#1 v1.5 SHA-256`), and Ed25519 certificate chains:

* `ca_load_os_pem() -> string` - Loads raw PEM trust bundle from the host OS.
* `ca_store_load_os() -> CaStore` - Parses OS root certificates into an in-memory `CaStore`.
* `ca_store_verify_chain(store: CaStore, certs_buf: raw i8, offs: raw i64, lens: raw i64, n_certs: i64) -> bool` - Verifies a DER certificate chain against `store`.

---

## 18. `std/async.gat` - Unified Async TCP Reactor (`kqueue` / `epoll` / `IOCP`)

Import: `import "std/async.gat";`

High-level non-blocking async TCP client/server primitives powered by `AsyncReactor` (`kqueue` on macOS, `epoll` on Linux, `IOCP` + `WSAPoll` on Windows) and `async fn` / `await`:

* `async_reactor_new() -> AsyncReactor` - Creates a platform-native async I/O reactor.
* `async_reactor_post_wakeup(r: AsyncReactor, key: i64) -> bool` - Wakes the reactor loop (e.g. via `PostQueuedCompletionStatus` on Windows).
* `async_tcp_listen(r: AsyncReactor, ip: string, port: i64) -> Result<AsyncTcpListener, string>`
* `async fn async_tcp_accept(listener: AsyncTcpListener) -> Result<AsyncTcpStream, string>`
* `async fn async_tcp_connect(r: AsyncReactor, host: string, port: i64) -> Result<AsyncTcpStream, string>`
* `async fn async_tcp_write(stream: AsyncTcpStream, data: string) -> Result<i64, string>`
* `async fn async_tcp_read(stream: AsyncTcpStream, max_bytes: i64) -> Result<string, string>`
* `async_tcp_close(stream: AsyncTcpStream)` / `async_listener_close(listener: AsyncTcpListener)`


