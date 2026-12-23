# ZEROward Local

외부 ALEPH, AI 게이트, Workbench 등 기존 교육·연동 모듈을 패키지에 포함하지 않는 독립 실행 배포판입니다. PC 진단 기능은 기존 ZEROward의 로컬 진단 모듈 두 개를 재사용합니다. 접근 제어·XDR은 별도의 표시된 합성 데모이며 실제 원격 연결이나 위협 탐지가 아닙니다.

## Windows 설치 패키지 개발자 빌드
Windows x64 PC에서 Inno Setup 6.5 이상을 설치하고 저장소 최상위 폴더의 PowerShell에서 실행합니다.

```powershell
powershell -NoProfile -File .\installer\Build-LocalEdition.ps1
```

공식 Node.js 24.24.0 x64 ZIP을 내려받아 배포 시 확인한 SHA-256과 일치하는 경우에만 런타임을 포함합니다. 소스는 명시된 파일 목록만 스테이징합니다.

`installer/output/local/ZEROward-Local-0.1.0-Windows-x64.zip`에는 Inno Setup 설치 마법사, 설치 안내, 런타임 라이선스, 설치 파일 해시가 포함됩니다.

원 개발 프로젝트는 기존대로 `on-client`에서 실행합니다. Local 설치판은 충돌을 피하기 위해 포트 5190을 사용합니다.
설치 파일은 서명되지 않았으므로 보안 정책에 따라 설치할 수 없는 PC가 있을 수 있습니다.

## GitHub Actions

[`Build ZEROward Local Windows installer`](https://github.com/ydv721/ZEROward/actions/workflows/build-zeroward-local.yml)는 Windows 러너에서 설치, 로컬 서버 실행, 진단 API, 종료, 제거를 검증하고 ZIP 및 SHA-256을 아티팩트로 생성합니다. 공개 프리릴리스는 해당 워크플로를 수동 실행하며 publish를 선택하거나 일치하는 버전 태그를 생성한 경우에만 게시됩니다.
