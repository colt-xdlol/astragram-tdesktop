# AstraGram Windows x64 on Codemagic

1. Add `https://github.com/colt-xdlol/astragram-tdesktop` to Codemagic.
2. Select the branch containing `codemagic.yaml` and the `astragram-windows` workflow.
3. Enable billing for the `windows_x2` machine.
4. Create an environment variable group named `astragram`, available to this app:
   - `TDESKTOP_API_ID`: the API ID accepted by your server.
   - `TDESKTOP_API_HASH`: its 32-character hexadecimal API hash; mark it secure.
5. Start the workflow. Download `AstraGram-Windows-x64.zip` from its artifacts and extract it before starting `AstraGram.exe`.

The workflow builds an unsigned Debug binary with Qt 6, MSVC 14.44 and SDK 10.0.26100.0, using Ninja rather than the Visual Studio solution generator. Debug is required by the repository's agent instructions. Automatic updates and crash reporting are disabled because their inherited endpoints belong to Testgram.

The bootstrap data centers 1, 2 and 3 use `2.27.202.74:20443` in both production and test mode. No built-in IPv6 endpoints are supplied. The server may provide new endpoints through MTProto configuration. Existing profiles may retain previously saved server configuration; the packaged `TelegramForcePortable` directory gives this build its own profile when kept alongside the executable.

The RSA public keys are inherited from the fork. The server must have the corresponding private key and support this client's MTProto/API schema. Changing the IP alone does not establish protocol compatibility. No login or handshake has been verified.

The workflow has a 120-minute timeout. A cold dependency build may exceed it or available disk space. Codemagic dependency caches are also size-limited; caching the full library tree is best-effort. If these limits are reached, supply prebuilt dependencies from a trusted artifact store or use a larger/self-hosted runner. This configuration has been checked statically, but has not yet completed a Codemagic build.

Inherited website/help links remain unchanged until an AstraGram website is provided. Upstream source paths and the CMake target remain named `Telegram`; the downloadable executable and displayed application name are AstraGram.
