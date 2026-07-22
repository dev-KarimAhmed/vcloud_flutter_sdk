## [0.2.0]

- Added signed VCloud v4 client configuration with `apiKey`, `secretKey`, base URL, and timeout support.
- Added `Rooms`, `Recordings`, `Analytics`, and `Branding` resource namespaces.
- Added v4 room, recording, analytics, branding, response, and typed error models.
- Added HMAC-SHA256 request signing, multipart branding uploads, and recording URL parsing.
- Deprecated v3 root-level client helpers and models where a v4 resource replacement exists.
- Retained deprecated v3 compatibility routes for room status and room joining.
- Changed the canonical `EndRoomResponse` and `FetchPastRoomsResponse` to their v4 payload shapes.

## [0.1.0] - Initial release
- First public release of vcloud_flutter_sdk_github.
- Added core features and initial API.

## 1.0.0

- Initial version.
