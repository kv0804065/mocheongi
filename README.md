# 모청이 — 모바일 청첩장 (BETA)

> 모든 청첩장을 이곳에서 해결하세요
> **모**바일로 간편하게 · **청**첩장을 예쁘게 · **이**제 3분이면 끝

## 베타 운영 방식
- **이메일 + 비밀번호**로 회원가입·로그인 (메일 링크·카카오 로그인도 가능)
- 가입·로그인·로그아웃·실패 기록이 관리자 화면 **회원 · 로그인 기록**에 남아요
- 가입할 때 필수 약관(이용약관·개인정보·만 14세 이상) 동의
- 로그인해야 청첩장을 발급할 수 있어요
- 신규 가입하면 **5,000P 쿠폰(30일)** → 청첩장 1개 무료 발급
- 결제는 사업자등록 후 연결 예정

## 1. 배포하기 (Render)
1. 깃허브에 새 저장소를 만들고 `index.html`, `render.yaml`, `README.md`, `supabase.sql` 업로드
2. render.com 가입 (깃허브 계정으로) → **New → Static Site**
3. 방금 만든 저장소 선택 → 설정
   - Build Command: 비워두기 (또는 `echo "no build"`)
   - Publish Directory: `.`
4. **Create Static Site** → 1~2분 뒤 `https://<이름>.onrender.com` 주소가 생겨요
5. 이후 깃허브에 파일을 다시 올리면 Render가 자동으로 다시 배포해요

> `render.yaml`이 있어서 **New → Blueprint**로 저장소를 고르면 설정이 자동으로 채워져요.
> 키를 넣기 전에는 **베타 모드**로 동작해요(로그인·청첩장이 그 기기에만 저장).

## 2. Supabase 연결 (무료) — 어디서나 로그인·링크·방명록이 되게
1. supabase.com 가입 → New project
2. **SQL Editor**에 `supabase.sql` 내용을 붙여넣고, 맨 아래 `내이메일@example.com`을 내 이메일로 바꾼 뒤 **Run**
   - 이메일 확인 메일 없이 바로 가입되게 하려면 **Authentication → Providers → Email → Confirm email** 끄기 (베타 때 편해요)
3. **Authentication → URL Configuration**
   - Site URL: `https://<이름>.onrender.com`
   - Redirect URLs에도 같은 주소 추가
4. **Project Settings → API**에서 `Project URL`, `anon public` 키 복사
5. `index.html`에서 `const CFG={` 부분을 찾아 넣기
   ```js
   supabaseUrl:'https://xxxx.supabase.co',
   supabaseAnonKey:'eyJ...',
   admins:['내이메일@gmail.com'],
   ```
6. 다시 업로드하면 끝

⚠️ `service_role` 키는 절대 index.html에 넣지 마세요. `anon` 키만 넣어요.

### (선택) 카카오 로그인
Supabase **Authentication → Providers → Kakao**를 켜고 카카오 개발자 앱의 REST 키·시크릿을 넣은 뒤, `CFG.kakaoLogin:true`로 바꾸면 돼요.

## 수정하는 법
`index.html` 한 파일에 전부 들어 있어요. 고친 파일을 다시 올리면 1~2분 뒤 반영돼요.

## 약관 문서
이용약관·개인정보처리방침 초안이 `index.html` 안의 `const DOCS=` 부분에 있어요. 운영자 이메일 등 괄호 안 내용을 채우고, 정식 오픈 전에 한 번 검토받는 걸 권해요.
