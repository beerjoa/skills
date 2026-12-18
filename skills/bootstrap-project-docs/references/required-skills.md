# 필수 스킬

`bootstrap-project-docs`는 아래 세 스킬의 지정 파일만 읽는다. 스킬 이름이 같아도 출처가 다르면 파일 구성이 다르므로, 이름이 아니라 **확인 대상 파일**로 판정한다.

| 스킬 | 출처 | 확인 대상 파일 | 설치 명령 |
|---|---|---|---|
| `acquire-codebase-knowledge` | github/awesome-copilot | `references/inquiry-checkpoints.md`, `references/stack-detection.md` | `npx skills add github/awesome-copilot --skill acquire-codebase-knowledge -g` |
| `codebase-documenter` | ailabs-393/ai-labs-claude-skills | `assets/templates/README.template.md`, `assets/templates/API.template.md` | `npx skills add ailabs-393/ai-labs-claude-skills --skill codebase-documenter -g` |
| `mermaid-diagrams` | softaworks/agent-toolkit | `references/sequence-diagrams.md`, `references/erd-diagrams.md` | `npx skills add softaworks/agent-toolkit --skill mermaid-diagrams -g` |

`domain-modeling`은 용어집 형식의 출처다. 작성 규칙은 [문서 계약](document-contract.md#glossary)에 포함되어 있으므로 별도 설치가 필요 없다.

## 확인 위치

다음 위치에서 `<스킬 이름>/SKILL.md`와 확인 대상 파일이 있는지만 확인한다. 이 단계에서 내용을 읽지 않는다. 세션의 사용 가능한 스킬 목록에 경로가 나오면 그 경로를 먼저 확인한다.

1. 작업 디렉터리부터 저장소 루트까지의 `.agents/skills/`
2. `~/.agents/skills/`
3. `~/.codex/skills/`
4. `~/.claude/skills/`

설치 명령은 사용자의 승인 없이 실행하지 않는다. `-g`는 사용자 전역 설치이고, 빼면 현재 프로젝트에 설치한다. 설치 후 같은 세션의 스킬 목록에 바로 보이지 않아도 확인 대상 파일이 있으면 경로로 읽어 진행한다.

같은 이름의 폴더는 있는데 확인 대상 파일이 없으면 출처가 다른 스킬일 수 있다. 그 경로를 알리고, 교체 여부는 사용자가 정하게 한다. 기존 폴더를 덮어쓰거나 지우지 않는다.

## 읽는 파일

| 스킬 | 읽는 파일과 시점 | 따르지 않는 것 |
|---|---|---|
| `acquire-codebase-knowledge` | `references/inquiry-checkpoints.md`: 코드 조사 전. `references/stack-detection.md`: 매니페스트로 스택을 판별할 수 없을 때만 | `SKILL.md`의 Output Contract·Workflow, `docs/codebase/` 7개 파일, 템플릿 복사, `scan.py` 무승인 실행, `[TODO]`·`[ASK USER]` 표기 |
| `codebase-documenter` | `assets/templates/README.template.md`: onboarding 작성 전. Quick Start·Common Tasks·Troubleshooting 구성만 가져온다 | 영문 템플릿 복사, 근거 없는 설계 이유("why")·Key Design Decisions, 실행하지 않은 절차를 검증된 것처럼 쓰기. API 문서 형식은 문서 계약을 따른다 |
| `mermaid-diagrams` | `SKILL.md`와 그릴 도표 유형의 reference 하나씩: 구성도 `architecture-diagrams.md`, 요청 흐름 `sequence-diagrams.md`, 분기 `flowcharts.md`, DB `erd-diagrams.md` | 확인되지 않은 참여자·관계를 그리기 |

`scan.py`는 사용자가 실행을 승인한 경우에만 저장소 밖 임시 경로로 출력하고, 결과는 조사 단서로만 쓴다.

## 조사 영역의 기록 위치

| inquiry-checkpoints 영역 | 기록할 문서 |
|---|---|
| STACK, STRUCTURE | onboarding(도구·버전·명령), architecture(소스 루트·진입점) |
| ARCHITECTURE, INTEGRATIONS | architecture, features |
| CONVENTIONS, TESTING | onboarding의 코드 규칙·테스트 항목 |
| CONCERNS | 근거가 있는 현재 동작·제약만 관련 문서의 주의 사항에 쓴다. 개선안·우선순위는 쓰지 않는다 |

확인하지 못한 내용은 본문에 "확인 필요"로 표시하고, 코드·설정이 가리키는데 해소되지 않는 항목만 open-questions에 둔다.
