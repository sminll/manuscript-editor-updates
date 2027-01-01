# AI 원고 편집기

Windows용 반도체·공학 전문서적 원고 자동 편집 도구입니다. HWP/HWPX 문서를 여러 개 등록하면 Claude Code를 이용해 문체를 유지하며 축약·교정하고, 검토 후 편집된 문서를 **HWPX(기본), HWP 또는 두 형식**으로 저장하도록 설계했습니다.

**현재 배포 버전: v1.2.6 (HWPX 무인 자동 편집 — 한글 접근 허용 창 대기 제거)**

- [최신 EXE 직접 다운로드](https://raw.githubusercontent.com/sminll/manuscript-editor-updates/main/ManuscriptEditor-1.2.6.exe)
- [EXE 실행 불가 시 진단용 ZIP](https://raw.githubusercontent.com/sminll/manuscript-editor-updates/main/ManuscriptEditor-1.2.6-diagnostic.zip)
- v1.2.6 EXE: **114,688바이트**, SHA-256: `c28cee7eba471917c24fbc6d2bcf14cb607041b8d92809642965ff466dcd1147`
- [현재 업데이트 정보](https://github.com/sminll/manuscript-editor-updates/blob/main/release.json)

> **아버지 노트북 첫 시험:** [9번의 Claude용 자동 시험 절차](#9-아버지-노트북에서-claude가-직접-실제-테스트하는-방법)를 이용하세요.

> Windows CI의 한글 없는 HWPX 자동 편집/통합(Claude 모의 응답)과 EXE 시작·종료 회귀 검사는 아래에 기록합니다. 아버지의 Claude 실계정으로 전 권 편집 및 자동 업데이트 교체 시험은 별도입니다. 작은 원고부터 시험하고 출판 전 저자가 기술 내용과 문체를 최종 검수하세요.

## v1.2.6 한글 접근 허용 창으로 자동 편집이 멈추는 문제 수정

[PR #3](https://github.com/sminll/manuscript-editor-updates/pull/3)만 병합하고 원본 빌드 소스에 동일하게 반영했다. HWPX 입력·출력의 기본 작업에서는 한글 COM을 호출하지 않는다. 원본에 저장된 줄 배치를 이용해 원본 쪽수를 계산하고 편집본은 추정 쪽수로 표시한다. 기존 서식/본문/개체 검증을 유지하며 권별 HWPX 통합도 직접 처리한다. 서식 또는 내용 대조 실패 시 통합본을 공개하지 않는다.

- 기존 프로젝트도 기본적으로 한글 사용이 꺼져 있다. **2 편집 설정 → 결과 형식 HWPX (기본) → 한글로 쪽수 확인·통합 (파일마다 접근 허용 창이 뜹니다) 체크 해제 → 편집 설정 저장** 후 전체 자동 편집을 시작한다.
- 정확한 실측 쪽수, HWP 입력/출력 또는 한글 COM 통합이 필요하면 해당 옵션을 켠다. 이 모드와 별도의 **실제 연동 테스트**는 여전히 한글을 사용하며 접근 허용 창이 나타날 수 있다. 한글 보안 설정을 우회하거나 팝업을 강제 승인하지 않는다.
- PR #3의 [Windows 테스트](https://github.com/sminll/manuscript-editor-updates/actions/runs/53104672496)에서 한글을 호출하면 실패하도록 설정한 상태로 두 장 편집, 통합, 원본 불변, 잘못된 통합 거부 및 기존 덮어쓰기 검사가 모두 통과했다. [v1.2.6 서명 EXE 검증](https://github.com/sminll/manuscript-editor-updates/actions/runs/53105429137) 에서 SHA-256/RSA 검증, 기본 한글 미사용 편집·통합, 기존 파일 덮어쓰기 및 실제 EXE 창 표시·종료·상태 보존 연속 두 회가 모두 통과했다. 자세한 범위는 [TEST_REPORT.md](TEST_REPORT.md)에 기록한다. 실제 Claude 계정으로 전체 책 편집은 별도 검증이다.
- v1.2.5 실행 중에는 작업이 완료/중지된 뒤 **4 연결 및 업데이트 → 지금 업데이트 확인**으로 업데이트한다. 이전 오류로 앱을 열 수 없다면 최신 EXE 직접 다운로드 링크를 사용한다. 원본과 기존 프로젝트를 삭제하지 않는다.

## v1.2.5 기존 파일 덮어쓰기 오류 수정

[PR #2](https://github.com/sminll/manuscript-editor-updates/pull/2)에서 Windows PowerShell 5.1이 `[IO.File]::Replace`의 백업 경로 문자열 인자 `$null`을 빈 문자열로 바꾸어 설정 파일을 재저장할 때 '경로의 형식이 잘못되었습니다' 오류로 종료되는 원인을 확인했다. 원본 빌드 소스의 **동일한 세 줄**(설정/상태 JSON 저장, 결과 파일 교체, HWPX 저장)에 `[NullString]::Value`를 반영했다. PR 소스와 바이트 단위 일치 확인 후 버전만 1.2.5로 올렸다. 백업 경로가 실제 존재하는 자동 업데이트 교체 코드는 그대로 유지했다.

[PR #2 Windows PowerShell 5.1 CI](https://github.com/sminll/manuscript-editor-updates/actions/runs/53100998282)에서 기존 설정/결과/HWPX 덮어쓰기 3건과 직접 실행한 편집기 창 표시 2회가 성공했다. 새 EXE의 내장 스크립트·PE·RSA 서명·해시 및 모의 실행기 테스트도 통과했다. 추가로 [v1.2.5 실제 서명 EXE Windows CI](https://github.com/sminll/manuscript-editor-updates/actions/runs/53101568798)에서 동일한 배포 바이너리의 SHA-256/RSA 확인, 기존 설정·결과·HWPX 덮어쓰기 세 건, 창 표시→정상 종료/상태 저장→재실행→정상 종료 두 번 모두 통과했다. 아버지 노트북에서의 한글·Claude Code 연동 및 전체 자동 편집·자동 업데이트 교체는 별도 시험이다.

**1.2.3/1.2.4 사용자는 업데이트 직전에 같은 설정 저장 오류가 발생할 수 있으므로 반드시 위 v1.2.6 EXE를 직접 다운로드한다.** 기존 원고, 설정, 프로젝트는 삭제하지 말고 편집기만 종료 후 새 EXE를 실행한다. 기존 설정을 유지한 상태에서 실행 → 정상 종료 → 재실행을 확인한다.

## v1.2.4 Windows 창 표시 수정

[아버지 노트북의 시험 결과(PR #1)](https://github.com/sminll/manuscript-editor-updates/pull/1)에서 v1.2.3은 Windows 실행 거부 오류가 해소되었으나 편집기 창이 보이지 않았다. 실행기에서 `STARTF_USESHOWWINDOW/SW_HIDE`와 `-WindowStyle Hidden` 두 설정을 제거했다. 콘솔 창만 `CREATE_NO_WINDOW`로 숨긴다. 시작 상태 파일에는 이제 버전, PID, 단계, WinForms 가시성 및 창 핸들을 기록하며, 중복 실행은 기존 앱의 상태 파일을 덮어쓰지 않는다. 편집 엔진은 변경하지 않았다.

**v1.2.3이 아직 숨겨진 상태로 실행 중이라면 다른 작업과 문서를 저장한 후 Windows를 한 번 다시 시작한다.** 기존 백그라운드 편집 작업이 없다는 것을 확인하고 위의 v1.2.6 EXE를 직접 다운로드해 실행한다. 모든 PowerShell 프로세스를 강제 종료하거나 원고/설정/프로젝트를 삭제하지 않는다. 앱 창이 실제 화면에 표시되고 `%LOCALAPPDATA%\AI원고편집기\startup_status.json`에서 version=1.2.6, stage=window_opened, visible=true를 확인한다. UI가 표시되지 않으면 상태 파일과 시작 오류 로그를 기록해 개발자에게 알려준다.

모의 Win32 API 회귀 검사에서 이전 실행기는 실패하고 수정본은 통과했다. 실제 Windows 창 표시와 이후 연동은 재시험이 필요하다. PR #1의 기존 시험에서 HWPX 두 개의 한글 열기/저장 및 구조 보존은 통과했으나, 자동 축약·Claude Code 연동·전체 편집·재개·업데이트·HWP 저장은 미검증이다.

## v1.2.3 Windows 시작 호환성 수정

v1.2.2에서 Windows의 '현재 이 PC에서는 이 앱을 실행할 수 없습니다' 오류가 보고되었습니다. 기존 수동 PE 헤더 생성 대신 GNU PE 링커가 정상 DOS 헤더/구획/재배치 정보를 생성하도록 실행기를 재빌드했습니다. x64 Windows용입니다. 시작 오류는 `%LOCALAPPDATA%\AI원고편집기\startup_error.log`, 실행 단계는 `startup_status.json`에 기록됩니다. PE 구조·15개 Win32 import·체크섬·내장 스크립트, 실제 실행기 기계어의 모의 Win32 API 동작을 검사했습니다. 후속 PR #1에서 실제 Windows 실행 거부가 해소된 것으로 확인되었지만 창 표시 오류가 발견되었습니다. 편집 엔진의 서식 보존 로직은 유지했습니다.

이전 EXE가 시작되지 않으면 자동 업데이트도 작동하지 않으므로, 위 v1.2.6 직접 다운로드 링크로 새 파일을 받아 실행합니다. 링크를 다른 이름으로 웹페이지 저장하지 말고 실제 바이너리를 받습니다. 파일 속성의 크기와 SHA-256을 대조하세요.

## v1.2.2 실제 원고 서식 재검증

실제 HWPX 2개, 상위 문단 7,838개의 서식·목차를 비교했습니다. 가운데 점 목차 1,381개, 보호 목차/목록 총 2,654개와 본문 앞뒤 공백을 보존합니다. 캐시 제거 전후 서식 지문 및 19개 실제 축약 샘플 검증 통과. HWP 왕복/권별 통합은 이제 모든 문단의 해석된 서식과 개체까지 대조하여 차이가 있으면 안전한 HWPX를 남깁니다. 자세한 검증 범위와 한계: [TEST_REPORT.md](https://github.com/sminll/manuscript-editor-updates/blob/main/TEST_REPORT.md).

## v1.2.1 실제 원고 샘플 검증

두 로컬 원고의 20개 문단을 실제로 검토하여 19개 축약, 문단 내부 번호가 있는 1개는 보호했습니다. 목차/목록 순서, 표·그림·수식 XML 및 원본 해시 보존을 검증했습니다. 전체 문서의 Windows/Claude 동작 시험과 페이지 수 측정은 미완료입니다. 자세한 집계와 범위는 [TEST_REPORT.md](https://github.com/sminll/manuscript-editor-updates/blob/main/TEST_REPORT.md)를 참고하세요.

## 1. 처음 한 번만 준비할 것

| 항목 | 필요한 조건 |
| --- | --- |
| 운영체제 | Windows 10/11 64비트 |
| 실행 환경 | Windows PowerShell 5.1 (일반적인 Windows 기본 구성) |
| 문서 프로그램 | HWPX 기본 편집에는 한글 COM 불필요. HWP 입출력·실측 쪽수 및 화면 검수에는 한컴오피스 한글 필요 |
| AI | Claude Code 설치 및 사용 가능한 Claude 계정 로그인 |
| 요금제 | Claude Pro 등 Claude Code를 지원하는 요금제 |
| 인터넷 | Claude 편집 및 GitHub 자동 업데이트에 필요 |

- Python, 개발 환경, OneDrive 및 GitHub 계정은 **편집기를 사용하는 사람에게 필요하지 않습니다**.
- Claude Code는 [공식 설치 안내](https://code.claude.com/docs/en/setup)에 따라 설치합니다. Claude Pro 계정과 Claude Code는 같은 계정으로 로그인합니다.
- 구독 사용량과 API 사용 요금은 별개입니다. 프로그램은 구독 계정의 Claude Code 사용을 의도하며 별도의 API 키를 입력하지 않도록 구성했습니다. Claude 사용량 제한은 계속 적용되므로 계정의 사용량·과금 상태를 확인합니다.
- 한글 COM 자동화는 설치 버전에 따라 호환성, 보안 승인 및 라이선스 조건이 다를 수 있습니다. [한컴 공식 오토메이션 안내](https://developer.hancom.com/hwpautomation)를 참고하세요.

## 2. 프로그램을 처음 실행하는 방법

1. 위의 EXE 링크를 열고 GitHub에서 파일을 다운로드합니다.
2. 다운로드한 실행 파일을 바탕화면 등 관리하기 쉬운 위치에 옮깁니다.
3. 더블클릭하여 프로그램을 실행합니다. 별도의 프로그램 설치 마법사는 없습니다.
4. 프로그램의 **4 연결 및 업데이트** 탭에서 **연결 환경 점검**을 클릭합니다.
5. Claude Code가 검색되지 않으면 **Claude 설치 안내**를 통해 설치하거나 **Claude 실행 파일 선택**으로 실제 실행 파일을 지정합니다.
6. Claude 계정 로그인이 필요한 경우 **Claude 로그인**을 클릭하고 직접 로그인을 완료합니다.
7. **실제 연동 테스트**는 선택 사항입니다(한글 COM을 사용하여 접근 허용 창이 뜰 수 있음). HWPX 무인 편집만 시험할 때는 아래 9-3의 소량 시험부터 실행합니다. 별도 한글 연동 검증에서는 합성 문서로 Claude 축약, HWP/HWPX 저장 및 재열기를 시험합니다.
8. 실제 원고를 Claude 서비스에 전달하는 것에 동의하는 경우에만 해당 동의 항목을 체크하고 **연결 설정 저장**을 누릅니다.

실행 파일은 Authenticode 코드서명이 없으므로 Windows 보안 경고가 나올 수 있습니다. 출처와 게시된 파일을 확인하고, 보안 설정을 무조건 해제하거나 승인하지 않습니다.

## 3. 원고를 등록하는 방법

**1 원고 등록** 탭을 사용합니다.

1. 새 책 프로젝트를 만들거나 기본 프로젝트 제목을 원하는 이름으로 변경합니다.
2. 제1권을 선택하고 **한글 파일 추가** 또는 **폴더 전체 추가**를 클릭합니다.
3. 제1권의 HWP/HWPX 원고를 등록합니다.
4. 제2권도 같은 방법으로 등록합니다.
5. 파일 순서를 확인하여 위/아래 버튼으로 장 순서를 정리합니다. 필요하면 파일을 제외하거나 권을 변경할 수 있습니다.

프로그램은 등록 파일을 로컬 작업 폴더에 복사해 처리합니다. **원본 파일은 덮어쓰거나 삭제하지 않습니다.** 동일한 파일은 중복 등록 여부를 확인합니다.

### 목차 및 서식 자동 보호 (v1.2.2)

- 제n권·제n장·절, `1.`, `1.1`, `1.1.1`, `①`, `·`, `ⓐ`, `＊` 등의 번호 및 기호가 붙은 문단, 한글 자동 번호 문단은 제목 전체를 잠급니다. 제목·목록 순서, 원래 계층, 들여쓰기와 서식은 변경 대상에서 제외합니다. 문장 중간의 동그라미 번호 및 문장 직후 가운데 점 목록도 보호합니다. 숫자·수치 단위, 영문 약어/재질 코드, 한영 병기와 기존 종결체를 저장 직전에 다시 검사합니다.
- HWPX 원본 ZIP을 복사한 뒤 일반 텍스트 문단만 ID 단위로 고칩니다. 표·그림·수식·복합 서식·짧은 제목 문단 및 기타 구성 파일을 보호합니다. 목차와 문단 순서, 개체 수, XML 구조, 변경 금지 파일 해시를 대조합니다. 문단 앞뒤 원본 공백도 유지합니다. 편집이 발생한 경우 선택적 줄 배치 캐시를 제거하여 한글이 조판을 다시 계산하도록 합니다. 실제 문단 속성과 스타일 정의는 유지됩니다.
- HWP 입력은 한글에서 HWPX로 변환한 뒤 처리합니다. HWP 출력은 한글 COM으로 변환하고 왕복 검사를 시행합니다. 변환 결과의 문단별 서식 정의(들여쓰기, 정렬, 탭, 글꼴, 크기, 번호, 개체 등)를 비교합니다. 변환이 실패하면 안전한 HWPX 개별 편집본을 남깁니다. 통합본도 같은 서식 검증에 실패하면 게시하지 않습니다. 동일한 서식의 다른 XML 표현도 보수적으로 거부될 수 있습니다.
- HWPX의 미리보기 이미지·텍스트 캐시는 원본일 수 있습니다. 한글에서 열고 저장하여 갱신합니다. 원본 포맷 보존을 최우선으로 하므로 모든 페이지 레이아웃과 HWP 변환 서식의 시각적 일치까지 검증된 것은 아닙니다.

## 4. 원하는 편집 방식 설정하기

**2 편집 설정** 탭에서 한 번만 입력하고 저장합니다. 이후에는 같은 지침이 Claude에 자동으로 전달되므로 매번 프롬프트를 작성할 필요가 없습니다.

### 예시: 총 1,600쪽 원고를 약 800쪽으로 축약

| 설정 | 권장 예시 |
| --- | --- |
| 편집 종류 | 축약 편집 |
| 분량 기준 | 목표 페이지 |
| 제1권 목표 | 500쪽 |
| 제2권 목표 | 300쪽 |
| 감축률 대안 | 50% |
| 문체 | 기존 원고 문체 분석 |
| 문장 종결 | 기존 원고 유지 |
| 예상 독자 | 현업 엔지니어 |
| 편집 강도 | 핵심 내용 보존 우선 |
| 모델 | Sonnet |
| 결과 형식 | HWPX (기본), HWP, HWPX + HWP 중 선택 |
| 한글로 쪽수 확인·통합 | 기본 체크 해제 (HWPX 무인 편집), HWP/실측이 필요할 때만 켜기 |
| AI 독립 재검토 | 선택 |
| 쪽수 초과 시 추가 축약 | 선택 (기본 HWPX에서는 추정 쪽수 기준) |
| 자동 재시도/재개 | 선택 |

목표 페이지와 감축률은 서로 다른 분량 설정 방식입니다. 실제 원고 분량에 따라 원하는 방식 하나를 선택합니다.

**저자 편집 지침 예시:**

> 반도체 인프라 전문서적에 적합한 저자의 기존 문체와 기술적 설명 방식을 유지한다. 중복되는 설명, 지나치게 긴 서론 및 장황한 문장을 간결하게 정리한다. 기술적 원리, 전문용어, 규격, 수치·단위, 안전기준, 인용 및 참고문헌은 임의로 삭제하거나 바꾸지 않는다. 새로운 기술적 사실을 추정하여 추가하지 않는다. 목표 분량을 맞추는 것보다 핵심 기술 내용의 정확성이 우선이다.

- 좋아하는 문체의 글을 **문체 참고 예문**에 붙여넣거나 TXT 파일로 등록할 수 있습니다.
- 문체에 꼭 유지할 표현이나 전문용어를 **반드시 보존할 용어·표현**에 등록할 수 있습니다.
- **편집 설정 저장**을 누릅니다. 다른 책에도 같은 문체를 쓰고 싶으면 **기본 문체 저장**을 이용합니다.
- 기본 HWPX 모드에서는 저장된 줄 배치로 원본 쪽수를 계산하고 편집본 쪽수는 추정합니다. 배치 정보가 없으면 감축률 기준으로 처리하고 쪽수 미측정으로 기록합니다. 정확한 쪽수를 확인하려면 편집 완료 후 한글에서 열거나 한글 사용 옵션을 켭니다. 목표 쪽수와 최종 조판 결과에는 차이가 있을 수 있습니다.

## 5. 자동 편집 시작 및 중단

**3 작업 및 결과** 탭에서 **전체 자동 편집 시작**을 클릭합니다.

프로그램이 원고 분석 → 구간 분할 → Claude 편집 → 수치·단위 및 AI 검토 → 필요시 재편집 → HWPX 원본 구조 보존 저장 → 선택적 HWP 변환 → 검증 후 권별 통합을 순서대로 진행합니다.

- **첫 구간 미리보기**는 선택 사항입니다. 매 구간마다 사용자가 승인하지 않아도 됩니다.
- 분량 및 기술적 누락 등을 검토하고, 반복 재시도에도 실패한 부분은 원문을 보존하거나 검토 필요로 표시하도록 설계했습니다.
- **일시정지**를 누르면 현재 구간 처리 후 정지합니다. 이후 **전체 자동 편집 시작**을 누르면 저장된 작업 상태를 활용합니다.
- Claude Pro 사용량 제한, 네트워크 오류 등의 경우 진행 상황을 저장하고 대기합니다. 앱이 열려 있고 자동 재시도가 활성화되어 있으면 제한적으로 재시도합니다.
- 노트북을 절전 또는 종료하면 작업이 중단될 수 있습니다. 장시간 편집 시에는 노트북을 전원에 연결하고 프로그램을 열어 두는 것을 권장합니다.

## 6. 완성된 파일과 검토 자료 확인하기

기본 저장 위치는 바탕화면의 다음 폴더입니다.

```text
AI 원고 편집 결과/
  책 제목_프로젝트ID/
    편집_버전ID/
      제1권/
        01_원고이름_편집본.hwpx
        제1권_최종통합본.hwpx
      제2권/
        01_원고이름_편집본.hwpx
        제2권_최종통합본.hwpx
```

- **결과 폴더 열기:** 검증 후 저장된 편집 HWPX/HWP 파일을 찾습니다.
- **원문/편집본 비교:** 등록 원고와 편집본 텍스트를 나란히 비교합니다.
- **검토 보고서 열기:** 추정 또는 한글 실측 페이지 수, 감축률, 오류 또는 검토가 필요한 구간을 확인합니다.
- **오류 구간 다시 시작:** 오류나 원문 유지로 처리된 구간을 다시 편집할 수 있습니다.
- **내부 작업 폴더:** 로컬 진행 상태 및 중간 작업 결과를 확인합니다. 작업 데이터를 임의로 삭제하지 않습니다.

통합본은 해당 권의 등록 파일을 처리할 수 있는 경우 생성됩니다. 읽기·저장 오류가 있으면 일부 파일 또는 통합본이 생성되지 않을 수 있습니다. 최종 책 발간 전에 검토 보고서와 원문을 비교하고 저자가 기술적 정확성, 출처, 문맥, 서식을 최종 확인합니다.

## 7. 자동 업데이트 (별도 설정 불필요)

v1.2.6은 이 GitHub 저장소를 자동으로 확인하도록 구성되어 있습니다. 아래 주소의 공개 업데이트 정보와 실행 파일을 읽는 방식입니다.

- [업데이트 매니페스트](https://raw.githubusercontent.com/sminll/manuscript-editor-updates/HEAD/release.json)
- [배포 저장소](https://github.com/sminll/manuscript-editor-updates)

1. **4 연결 및 업데이트** 탭에서 자동 적용 항목을 활성화하고 저장합니다.
2. **지금 업데이트 확인**을 누르면 현재 버전 상태를 확인할 수 있습니다.
3. 앱은 시작 후 및 실행 중 약 10분 간격으로 새 버전을 확인합니다. 작업 중에는 업데이트를 보류합니다.
4. 새 버전의 RSA 서명 및 SHA-256 해시를 검사한 뒤 파일 교체와 재실행을 진행하도록 구현되어 있습니다.

자동 업데이트는 새 버전이 공개 게시되었을 때만 작동합니다. v1.0.0(공유 폴더 방식)에서 전환하는 사용자는 **최신 v1.2.6을 한 번 직접 다운로드**해야 합니다. 이후에는 별도 GitHub 로그인이나 OneDrive 공유 폴더가 필요하지 않습니다.

이 저장소에는 배포 실행 파일, 업데이트 정보, 공개 편집 엔진 소스와 시험 코드 및 사용 안내·검증 문서만 게시합니다. 원고, 편집본, Claude 로그인 정보, 관리자의 개인 서명 키를 절대로 업로드하지 않습니다.

## 8. 문제 해결

| 증상 | 확인할 사항 |
| --- | --- |
| 현재 이 PC에서는 이 앱을 실행할 수 없습니다 | v1.2.6 직접 다운로드, 파일 크기 114,688바이트/위 SHA-256 대조, x64 Windows 확인. 아직 실패하면 진단용 ZIP 사용 | 
| 창이 보이지 않거나 이미 실행 중이라고 표시됨 | 이전 1.2.3 숨김 창을 종료하기 위해 다른 작업 저장 후 Windows 재시작, 1.2.6 직접 실행. startup_status.json의 version, stage, pid, visible을 확인 | 
| 경로의 형식이 잘못되었습니다 / 재실행 시 종료 | 1.2.6 직접 다운로드 후 기존 설정과 프로젝트를 그대로 유지한 상태에서 실행 및 재실행. 오류가 남으면 로그 확인 | 
| EXE가 실행되지 않음 | Windows 64비트, 프로그램 파일의 출처 및 PowerShell 실행 가능 여부를 확인. `%LOCALAPPDATA%\AI원고편집기\startup_error.log` 및 `startup_status.json` 확인 |
| Claude Code가 발견되지 않음 | 공식 설치 여부 확인, 설치 후 프로그램 재실행 또는 Claude 실행 파일 선택 |
| Claude 응답 실패 | 로그인이 완료되었는지, 계정의 사용량 한도와 인터넷 연결을 확인 |
| 한글 읽기/저장 실패 | 한컴오피스 한글이 실제 실행되며 COM을 지원하는지 확인, 승인 팝업 및 원고가 잠겨 있는지 확인 |
| 원고 등록 후 내용이 부족함 | 목차 잠금 및 구조 보호로 편집되지 않은 문단과 분석 오류를 보고서에서 확인 |
| 목표 페이지보다 많음 | 핵심 내용 유지 규칙과 실제 페이지 레이아웃의 차이를 확인하고 검토 보고서 확인 |
| 업데이트 확인 실패 | 인터넷 및 GitHub 공개 저장소 접근 여부 확인. 작업 중이면 완료 후 다시 확인 |
| 한글 접근 허용 창이 뜨며 자동 편집이 멈춤 | v1.2.6 확인 → 중단 후 HWPX 출력·한글 사용 체크 해제·설정 저장 → 재개. HWP와 별도 실제 연동 테스트에서는 승인 창이 나타날 수 있음 |
| 프로그램이 멈춘 것처럼 보임 | 현재 구간의 AI 응답 및 진행 상태 확인. 한글 사용 옵션이나 별도 연동 테스트가 켜져 있다면 승인 창 확인 |

EXE가 여전히 시작되지 않는 경우 진단용 ZIP을 별도 폴더에 압축 해제하고 `Run-Diagnostic.cmd`를 실행하여 오류 콘솔을 확인합니다. 진단 실행은 Windows의 PowerShell 보안 정책을 그대로 따르며 자동 업데이트 교체는 지원하지 않습니다. 스크립트가 차단되면 보안 정책을 변경하지 않고 오류 메시지를 관리자에게 알려주세요.

보안 승인은 필요한 파일과 작업에 한해 사용자가 직접 확인합니다. 보안 정책을 무조건 비활성화하거나, 원본·프로젝트 데이터를 삭제하는 방식의 문제 해결은 하지 않습니다.

## 9. 아버지 노트북에서 Claude가 직접 실제 테스트하는 방법

### 9-1. 처음 한 번만 보낼 지시문

로컬 Windows 파일과 터미널에 접근 가능한 Claude(예: Claude Code)에 아래 문장을 한 번 전달합니다. Cowork에서 시작하더라도 실제 Windows 파일/터미널에 접근할 수 없다면 Claude Code로 진행합니다.

> https://github.com/sminll/manuscript-editor-updates 의 README 9번을 읽고, 이 Windows 노트북에서 AI 원고 편집기의 실제 테스트를 직접 진행해 주세요. 제가 지정한 제1권 제5장과 제6장 HWPX 원고 두 개를 대상으로 합성 문서 연동 테스트부터 실제 본문의 샘플 축약 및 HWPX 저장까지 진행하세요. 원본 전체 목차(제n장, 1, 1.1, 1.1.1, ①, 가운데 점과 개념명, 하위 목록), 들여쓰기·문체·기술 수치가 유지되는지 확인하고 바탕화면에 결과를 모아 주세요. 실행 가능한 작업은 직접 수행하고 반복 프롬프트를 요구하지 마세요. 원고 폴더 지정, 계정 로그인, 원고 전송 동의 및 필수 보안 승인처럼 제가 직접 해야 하는 단계만 요청하세요. 원본 변경이나 외부 공개는 금지합니다. 실제 검사 결과와 실패 원인을 한국어로 설명하고, 전체 책 편집은 제가 허락한 뒤 진행하세요.

### 9-2. Claude의 실행 순서

아래 체크리스트를 실제 파일·로그·프로세스로 확인한다. 단순히 안내문을 반복해서 보여주는 것이 목표가 아니다.

1. **환경 준비** — Windows PowerShell 5.1, 한컴오피스 한글, Claude Code 설치 및 로그인 상태를 확인한다. 원고 두 파일의 경로를 아버지에게 한 번만 확인받는다. 다른 개인 파일을 검색하지 않는다.
2. **버전/업데이트 확인** — [release.json](https://github.com/sminll/manuscript-editor-updates/blob/main/release.json)의 version, file, sha256과 다운로드한 EXE SHA-256을 대조한다. **4 연결 및 업데이트 → 지금 업데이트 확인**을 실행한다. 새 버전이 없으면 실제 교체 시험은 미검증으로 남긴다. 출처와 보안 경고를 확인하고 보안 정책을 우회하지 않는다.
3. **합성 문서 시험 (한글 사용 모드에서만 선택)** — **4 연결 및 업데이트 → 연결 환경 점검 → 실제 연동 테스트**를 실행한다. GUI 제어가 불가능하면 아버지에게 버튼을 한 번 눌러 달라고 한다. 기존 작업이 진행 중이지 않아야 한다. %LOCALAPPDATA%\AI원고편집기\connection_test.json의 updated가 이번 시험 시각인지 확인한다. HWPX 무인 편집만 시험하는 경우 이 3단계는 생략하고 4~5단계로 진행한다. done=true는 시험 완료일 뿐 성공을 뜻하지 않는다. results에서 한글 HWP 생성/재열기, HWPX 구조, Claude 실제 응답, 실제 축약 및 HWPX 재열기가 각각 통과했는지 확인한다. HWP 왕복 서식 검증은 별도 기록한다.
4. **원고 전송 동의** — 아버지가 미출판 원고 일부를 Claude 서비스에 전달하는 것에 동의한 경우에만 앱 동의 항목을 직접 선택하고 **연결 설정 저장**을 한다. Claude가 동의 설정이나 로그인 정보를 임의 변경하지 않는다.
5. **실제 원고 시험** — 9-3의 소량 시험으로 HWPX 파일 두 개의 일부 본문을 실제 Claude로 각각 축약한다. 원본 전체의 구조가 포함된 복사본을 만들어 검사한다. 전체 원고를 AI에 보내거나 1,600쪽을 먼저 작업할 필요는 없다.
6. **실제 한글 화면 비교 (편집 종료 후 선택)** — 원본 복사본과 편집본을 한글에서 열어 제n장/번호 제목/동그라미 번호/가운데 점 개념명과 그 아래 들여쓰기된 본문을 비교한다. 글머리표, 글꼴 크기, 문단 간격도 확인한다. 화면 제어가 불가능하면 시각적 검사는 미검증으로 표시하고 대표 문단을 아버지가 확인하도록 안내한다.
7. **실사용 경로 시험** — 샘플 시험 통과 후 새 테스트 프로젝트에 작은 대표 HWPX(한글에서 별도 저장한 몇 쪽의 사본)를 등록한다. **2 편집 설정**에서 축약 편집, 감축률 50%, 기존 원고 문체 분석, 기존 원고 유지, 핵심 내용 보존 우선, AI 독립 재검토, 출력 HWPX 및 한글 사용 옵션 체크 해제를 설정한다. 결과 폴더를 테스트 전용으로 지정하고 **전체 자동 편집 시작**을 실행한다. 첫 구간 미리보기는 텍스트만 제공하므로 HWPX 저장 시험을 대신하지 않는다. 결과 파일/검토 보고서/쪽수/오류 구간/통합본을 확인한다.
8. **복구/형식 시험** — 작은 테스트 프로젝트에서 가능한 경우 일시정지 후 재개를 시험하고 완료 구간 재사용 여부를 확인한다. HWP도 필요하면 별도 시험에 HWP 선택 후 HWPX→HWP→HWPX 왕복 내용/서식 검증을 확인한다. 규격·문체 오류, 사용량 제한, 로그인 만료, 한글 승인 팝업은 구분해 보고한다. 무한 재시도 또는 실제 원고에 오류를 강제로 유발하지 않는다.
9. **완료** — 아래 9-4의 기준에 따라 결과를 보고한다. 샘플 시험 통과와 전 권 편집 완료는 구분한다. 저자가 전체 작업을 승인하면 제1권/제2권 원고 순서와 목표 쪽수를 확인하여 프로그램에서 자동 편집을 시작한다.

### 9-3. 실제 원고 두 파일 자동 샘플 시험 (Claude Code용)

이 절차는 v1.2.6 EXE가 로컬에 저장한 **기존 편집 엔진**을 이용한다. 별도 개발 환경이나 새 EXE 설치는 필요하지 않다. 아래 코드는 실제 Windows에서 실행 여부를 검증할 첫 시험 절차이며 다른 버전에서는 함수/형식 호환을 확인해야 한다.

EXE를 한 번 실행하고 Claude 로그인 및 원고 전송 동의를 완료한 상태에서, 기존 편집 작업이 없는지 확인한다. Windows PowerShell 5.1(STA)의 실행 권한 및 정책이 허용되는 경우에만 신뢰하는 로컬 런타임을 사용한다. 실행을 제한하는 보안 정책을 우회하지 않는다. 불가능하면 9-2의 앱 테스트 프로젝트를 사용한다.

Claude는 sources를 아버지가 지정한 실제 두 HWPX의 절대 경로로 바꿔 아래 코드를 실행한다. 파일당 첫 소구간(약 3,500자/최대 24문단, 단일 긴 문단 예외)만 편집하므로 전체 책을 처리하지 않는다. AI 재시도/독립 검토에 충분한 시간을 허용한다.

~~~powershell
$sources = @(
    'C:\실제_원고_폴더\제5장.hwpx',
    'C:\실제_원고_폴더\제6장.hwpx'
)
$ErrorActionPreference = 'Stop'
if ($sources.Count -ne 2) { throw '실제 HWPX 두 파일을 지정하세요.' }
foreach ($source in $sources) {
    if (!(Test-Path -LiteralPath $source -PathType Leaf) -or
        [IO.Path]::GetExtension($source) -ine '.hwpx') {
        throw '원고 경로 또는 형식을 확인하세요.'
    }
}
if (@($sources | ForEach-Object { (Get-Item -LiteralPath $_).FullName } |
    Sort-Object -Unique).Count -ne 2) { throw '서로 다른 두 파일이 필요합니다.' }

$root = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'AI원고편집기'
$runtime = Join-Path $root 'runtime_1.2.6.ps1'
if (!(Test-Path -LiteralPath $runtime -PathType Leaf)) {
    throw 'v1.2.6 EXE를 먼저 실행하거나 현재 버전을 확인하세요.'
}
# 설치된 엔진의 함수 부분만 로드하고 GUI는 시작하지 않는다.
$body = [IO.File]::ReadAllText($runtime)
$cut = $body.IndexOf('if($Mode -eq ''Worker'')')
if ($cut -le 0) { throw '런타임 형식이 다릅니다. 중단하세요.' }
. ([ScriptBlock]::Create($body.Substring(0, $cut)))
if ($script:Version -ne '1.2.6') { throw '버전 불일치' }
$app = App-Config
if (!$app.consent) { throw '저자가 앱에서 원고 전송 동의 및 저장을 해야 합니다.' }
$null = Resolve-Claude $app

$s = Default-Settings
$s.outputFormat = 'HWPX'
$s.useHancom = $false
$s.review = $true
$s.model = 'sonnet'
$folder = Join-Path (Desk) ('AI 원고 편집 테스트_' +
    (Get-Date -Format 'yyyyMMdd_HHmmss') + '_' +
    [Guid]::NewGuid().ToString('N').Substring(0, 6))
[IO.Directory]::CreateDirectory($folder) | Out-Null
$report = @()
$i = 0
foreach ($source in $sources) {
    $i++
    $dir = Join-Path $folder ('샘플_' + $i)
    [IO.Directory]::CreateDirectory($dir) | Out-Null
    $copy = Join-Path $dir '원본_복사본.hwpx'
    $out = Join-Path $dir '샘플_편집본.hwpx'
    $hash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
    $row = [ordered]@{
        file = [IO.Path]::GetFileName($source)
        result = '미검증'
        originalHashBefore = $hash
        originalHashAfter = ''
        originalUnchanged = $false
        headings = 0
        totalParagraphs = 0
        sampleParagraphs = 0
        changedParagraphs = 0
        sampleCharsBefore = 0
        sampleCharsAfter = 0
        reductionPercent = $null
        originalPages = 0
        editedPages = 0
        structure = '미검증'
        reviewFallback = $null
        message = ''
    }
    try {
        [IO.File]::Copy($source, $copy, $false)
        $a = Hx-Scan $copy
        $row.headings = $a.headings.Count
        $row.totalParagraphs = $a.paragraphs
        $batches = @(Hx-Batches $a.rows 3500)
        if (!$batches.Count) { throw '편집 가능한 본문 문단 없음' }
        $rows = @($batches[0].rows)
        $row.sampleParagraphs = $rows.Count
        $row.sampleCharsBefore = [int](($rows |
            Measure-Object -Property chars -Sum).Sum)
        $r = Hx-Edit $rows $s $app 0.5 $dir '기술서 문체와 각 문단의 원문 종결체 유지.'
        $row.reviewFallback = [bool]$r.fallback
        $row.sampleCharsAfter = [int]$r.chars
        $row.reductionPercent = [Math]::Round(100 *
            (1 - $row.sampleCharsAfter / $row.sampleCharsBefore), 2)
        $map = @{}
        foreach ($entry in $r.items) {
            $map[[string]$entry.id] = [string]$entry.text
        }
        $w = Hx-Write $copy $out $map $s
        $row.changedParagraphs = $w.changed
        $approved = @{}
        $compare = foreach ($p in $rows) {
            $new = [string]$map[$p.id]
            if ($new -cne $p.text) { $approved[$p.id] = $new }
            [pscustomobject]@{
                id = $p.id
                before = $p.text
                after = $new
                changed = ($new -cne $p.text)
                verificationIssues = (@(Hx-CheckCandidate $p.text $new $s) -join '; ')
            }
        }
        $compare | Export-Csv -LiteralPath (Join-Path $dir '원문_편집_비교.csv') -NoTypeInformation -Encoding UTF8
        Hx-VerifyNativeDelta $copy $out $approved
        $b = Hx-Scan $out
        if ($a.paragraphs -ne $b.paragraphs -or
            ($a.headings -join [Environment]::NewLine) -cne
            ($b.headings -join [Environment]::NewLine)) {
            throw '목차 또는 전체 문단 수 변경'
        }
        $row.structure = '통과'
        # 한글을 실행하지 않는다. 편집본은 추정 쪽수이며 0은 미측정이다.
        $row.originalPages = Hx-LayoutPages $copy
        $row.editedPages = Hx-LayoutPages $copy $map
        if (!$w.changed -or $r.fallback -or $row.reductionPercent -le 0) {
            $row.result = '검토 필요'
            $row.message = '축약 없음 또는 원문 유지/AI 검토 실패. 비교 CSV 확인.'
        } else {
            $row.result = '자동 샘플 시험 통과'
        }
    } catch {
        $row.result = '실패'
        $row.message = $_.Exception.Message
    } finally {
        try {
            $row.originalHashAfter = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
            $row.originalUnchanged = ($row.originalHashAfter -ceq $hash)
        } catch {
            $row.originalUnchanged = $false
        }
        if (!$row.originalUnchanged) {
            $row.result = '원본 해시 불일치 또는 확인 실패: 즉시 중단'
        }
        $report += [pscustomobject]$row
        Save-Json (Join-Path $folder '자동시험_결과.json') @($report)
    }
    if (!$row.originalUnchanged -or $row.result -eq '실패') { break }
}
$report | Format-Table file, result, headings, changedParagraphs, reductionPercent, originalUnchanged
Write-Host ('테스트 결과 폴더: ' + $folder)
~~~

샘플 편집본은 원본 전체의 복사본 중 일부 문단만 수정한 파일이다. 전체 쪽수가 50% 감소하지 않아도 정상이다. 샘플 글자 감축률과 전체 원고 분량 및 추정 쪽수는 별도로 기록한다. 한글을 열지 않고 진행하는 시험이며 실측 쪽수는 필요할 때만 별도 확인한다. Hx-VerifyNativeDelta는 원본 ZIP 전체를 비교하여 허용된 본문 텍스트 및 선택적 줄 배치 캐시 이외의 변경을 검출한다. 문단 속성/들여쓰기/번호/스타일과 개체 구조를 포함한다. 실제 한글 화면에서의 시각적 확인 및 기술적 의미·문체 검토는 별도이다. 실패·미검증 파일은 최종 결과로 사용하지 않는다.

### 9-4. Claude가 최종 보고해야 할 사항

바탕화면 테스트 폴더에 자동시험_결과.json, 원문_편집_비교.csv와 샘플 편집본을 보관하고 시험결과.md를 추가로 작성한다. 원고와 비교 자료는 로컬에만 보관한다.

| 검증 항목 | 합격 기준 |
| --- | --- |
| 앱 실행·버전·업데이트 | 실제 버전 및 조회 성공 확인, 새 버전 설치 여부는 별도 표시 |
| Claude 연동 | 실제 응답과 기술서 샘플 축약 성공 |
| HWPX 저장·구조 검사 | 두 실제 원고의 HWPX 출력 및 구조 대조 성공, 추정 쪽수 기록. 한글 화면 재열기/실측은 별도 |
| 원본 보호 | 두 원본 SHA-256 전후 일치 |
| 목차 | 제n장·1·1.1·1.1.1·①·가운데 점과 개념명·하위 항목의 문구/순서/계층/개수 유지 |
| 서식 및 들여쓰기 | 승인된 본문 텍스트 및 선택적 조판 캐시 외 구조 변경 없음, 화면 비교 수행 여부 별도 기록 |
| 문체·기술 의미 | 기존 종결체, 전문용어, 수치·단위·조건·예외·안전기준·인과관계 보존 검토, 새 사실 추가 없음 |
| 분량 | 실제 변경 문단 수, 샘플 감축률, 원본/편집본 쪽수 구분 |
| HWP | 선택한 경우만 왕복 내용·서식 비교 성공, 미통과 시 안전한 HWPX 사용 |
| 전체 자동 편집·복구 | 작은 테스트 프로젝트의 실제 결과/보고서, 일시정지/재개 확인 |

각 항목은 **통과 / 검토 필요 / 실패 / 미검증**으로 표시하고 근거 파일 경로를 적는다. 실제 실행하지 않은 항목을 통과 처리하지 않는다. AI 검토는 출판 전 저자 검수를 대체하지 않는다.

## 10. 개인정보·안전

원고와 중간 작업 데이터는 로컬 PC에 보관되지만, AI 편집을 위해 원고 일부가 Claude 서비스로 전달됩니다. 미출판 원고, 회사 기밀 및 개인정보를 처리하기 전에 저자 및 관련 권리자의 동의, 계정의 데이터 설정과 조직의 보안 정책을 확인하세요.

AI 자체 검토는 오류를 모두 발견할 수 없습니다. 반도체 인프라 전문서적의 안전기준·설비 기술·규격·수치에 대해서는 출판 전 저자의 전문 검수가 필요합니다.
