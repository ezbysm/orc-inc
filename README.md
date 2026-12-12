# 오크 주식회사 2.0

에르덴 대륙의 인간 상인이 가상의 왕립 거래소에 투자하여 군단을 키우고 아홉 영지를 통일하는 한국어 실시간 전투 전략 게임입니다. 데스크톱판은 Godot 4.7.2로 실행합니다. 실행과 조작은 [플레이 안내](native/PLAY.txt)를 참고하세요.

## 다운로드

운영체제에 맞는 파일을 선택하고 GitHub 파일 화면에서 **Download raw file**을 누르세요. 압축을 풀면 게임을 바로 실행할 수 있습니다.

| 운영체제 | 다운로드 | 실행 파일 |
| --- | --- | --- |
| Windows x64 | [Windows ZIP](downloads/OrcInc-Windows-x64.zip) | `OrcInc.exe` |
| macOS Apple Silicon 및 Intel | [macOS 2.0.1 ZIP](downloads/OrcInc-macOS.zip) | `OrcInc.app` |
| Linux x64 | [Linux 압축 파일](downloads/OrcInc-Linux-x64.tar.gz) | `OrcInc.x86_64` |

### macOS 2.0.1

새 ZIP을 별도 폴더에 풀고 `OrcInc.app`을 응용 프로그램 폴더에 복사하세요. 기존 저장 경로는 유지됩니다. 이전 버전의 앱 이름은 `오크 주식회사.app`입니다.

2.0.1은 서명에 쓰이는 실행 파일과 데이터 경로를 영문으로 통일하고 앱 구성 후 두 아키텍처에 각각 단일 SHA-256 CodeDirectory를 생성합니다. 이 배포본은 임시 서명이며 Apple Developer ID 서명과 공증을 받지 않았습니다. macOS가 인터넷에서 내려받은 앱의 실행을 제한할 수 있습니다. 이 경우 [공식 Godot](https://godotengine.org/download/macos/) 4.7.2에서 [2.0 게임 소스](downloads/OrcInc-2.0-Source.zip)를 풀고 `project.godot`을 가져온 다음 프로젝트 실행 버튼을 누르면 같은 게임을 플레이할 수 있습니다.

Windows 배포본은 미서명입니다.

[게임 플레이 영상](downloads/OrcInc-Gameplay.mp4) · [영상 ZIP](downloads/OrcInc-Gameplay.zip) · [2.0 소스 ZIP](downloads/OrcInc-2.0-Source.zip) · [전체 다운로드](downloads/) · [SHA-256 검증값](downloads/SHA256SUMS)

![오크 주식회사 실시간 전투](downloads/OrcInc-Battle.jpg)

## 데스크톱 개발

루트의 `project.godot`을 Godot에서 열거나 루트에서 다음 순서로 실행하세요.

```sh
godot --headless --import
godot --headless --script tests/native_test.gd
godot
```

`godot -- --demo`는 독립 테스트 슬롯에서 로고, 거래, 모집, 진군, 전투, 점령까지 재생하고 종료합니다. 일반 플레이와 데모의 저장 파일은 각각 `user://campaign.dat`와 `user://test-campaign.dat`입니다. 녹화에는 `godot --write-movie /tmp/orc.avi --fixed-fps 30 -- --demo`를 사용합니다.

- `native/campaign.gd`는 거래, 부대, 영지, 저장을 관리합니다. `native/data.json`은 기존 게임의 초기 데이터와 시세를 가져온 독립 데이터입니다.
- `native/battle.gd`는 대열 이동, 병사별 동작, 피격, 투사체와 카메라를 처리합니다. 큰 군단은 대표 병사로 축소해 그리며 전체 전투력은 모든 병력을 반영합니다.
- `native/main.gd`는 타이틀, 본영, 지도, 전투 명령과 사운드를 관리합니다. `art/`와 `native/media/`의 일러스트 및 스프라이트는 이 게임을 위해 생성했습니다.

## 데스크톱 배포

같은 버전의 공식 Godot 내보내기 템플릿을 설치한 뒤 다음 명령을 실행하세요. macOS 빌드는 임시 서명이며 Apple 공증을 받지 않았습니다. Windows 빌드는 미서명입니다.

```sh
mkdir -p dist/native
godot --headless --export-release Windows dist/native/OrcInc.exe
godot --headless --export-release Linux dist/native/OrcInc.x86_64
python3 tools/build_macos.py
```

macOS 프리셋은 **서명 전** 번들을 생성합니다. 최종 배포 파일은 반드시 `tools/build_macos.py`로 생성하세요. 이 스크립트는 macOS에서 시스템 codesign을, Linux에서 PATH에 설치된 rcodesign 0.29.0을 사용합니다. macOS에서 정식 배포하려면 키체인에 등록한 Developer ID Application 인증서 이름을 `APPLE_SIGN_IDENTITY`에, notarytool 키체인 프로필 이름을 `NOTARY_PROFILE`에 설정하세요. 두 항목을 함께 설정하면 서명 후 Apple 공증, 티켓 첨부, Gatekeeper 검증까지 통과해야 배포 파일이 교체됩니다. 설정하지 않으면 개발용 임시 서명으로 빌드합니다.

`python3 tests/verify_macos.py`는 번들의 실행 권한, 리소스와 두 CPU용 코드 페이지의 해시를 검사합니다. 인증서 신뢰와 공증 여부는 별도로 확인해야 합니다. Mac에서는 압축을 푼 위치에서 `codesign --verify --strict --all-architectures --verbose=2 OrcInc.app`으로 확인할 수 있습니다.

배포 시 native/PLAY.txt, native/GODOT*.txt, native/media/OFL.txt를 함께 제공합니다.

## 이전 브라우저 버전 1.0

다음 내용은 이전 턴제 버전에만 해당합니다. 두 버전의 저장 정보는 호환되지 않습니다.


빌드한 `orc-inc.html`을 최신 데스크톱 브라우저에서 여세요. 이미지와 스크립트가 모두 들어 있어 인터넷 연결이나 계정이 필요 없습니다. 진행 상황은 브라우저의 로컬 저장소에 기록합니다. 파일을 옮기거나 브라우저를 바꾸면 저장 기록이 이어지지 않을 수 있습니다. 브라우저가 파일 저장소를 제한하면 아래의 개발 서버에서 플레이하세요.

1. **왕국 소식**에서 다음 날 시장의 단서를 확인하고 **왕립 거래소**에서 종목과 수량을 선택해 매수합니다. 종목명 옆 물음표를 누르면 배당률과 10주 보유 혜택을 볼 수 있습니다.
2. **다음 날**을 누르면 주가가 변하고 영지 수입, 군비, 배당을 정산합니다. **보유 주식**에서 평가 손익을 보고 매도합니다. 거래 수수료는 매수와 매도 때 각각 0.5%로 골드 단위까지 올림합니다.
3. 본영의 **군단 현황**에서 오크 전사, 엘프 궁수, 인간 마법사를 모집합니다. **상단 장부**에서 보유 자산과 일일 수지를 확인하세요.
4. **세계 지도**에서 붉은 영지를 선택하고 출정합니다. 적의 태세에 맞는 금빛 명령을 고르면 치명타가 발생합니다. 승리하면 전리품과 영지 수입을 얻고 해당 보급 계약 기업의 다음 날 등락률에 8%p가 더해집니다.

### 브라우저 개발 및 배포

이 저장소 루트에서 Node.js 22 이상과 npm을 사용합니다. 앱은 외부 패키지 없이 실행됩니다.

- `npm start`로 개발 서버를 엽니다. 기본 포트는 3000이며 PORT 환경 변수로 변경할 수 있습니다.
- `npm test`로 경제, 전투, 대륙 통일 규칙을 검증합니다.
- `npm run build`로 단일 파일 `dist/orc-inc.html`을 만듭니다.
- 개발 서버를 실행하고 빌드한 뒤 다른 터미널에서 `npm run smoke`를 실행합니다. Python 3, Python Playwright, Chromium이 필요합니다. 다른 포트에서는 GAME_URL에 개발 서버 주소를 지정합니다.

브라우저 테스트는 1280×720 개발 화면과 390×844 오프라인 빌드에서 거래, 모집, 점령, 저장 복원, 초기화를 검증합니다. 관리형 Chromium의 파일 접근 제한 때문에 오프라인 테스트는 네트워크를 끈 컨텍스트에서 HTML 바이트를 첫 문서와 새로고침에 제공합니다.

게임 규칙은 `game.js`, 화면과 효과음은 `ui.js`, 레이아웃은 `style.css`에 있습니다. `art/`에는 이 게임용으로 생성한 판타지 일러스트와 아이콘을 WebP로 담았습니다.
