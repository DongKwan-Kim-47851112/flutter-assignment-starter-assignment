# 📈 Naver Stock Watchlist App (Flutter 과제)

국내 주식 데이터를 **Naver API 기반으로 연동**하여  
검색 → 관심종목 → 날짜별 시세 → 상세 차트까지 연결되는 Flutter 앱을 구현한 과제입니다.

---

# 🧩 과제 구조

이 과제는 크게 3가지 핵심 영역으로 구성됩니다.

| 영역내용 | 설명 |
|----------|------|
| 데이터 연동 | Naver API 호출 → DTO 파싱 → Repository → 앱 모델 |
| UI 구현 | Figma 기반 검색 결과 / 토스트 / 날짜 선택 바텀시트 |
| 상태 동기화 | 즐겨찾기 ↔ 검색 결과 / 날짜 변경 ↔ 목록·상세 동기화 |

---

# 🚀 전체 진행 흐름

초기 테스트 실행 시 대부분 실패 상태에서 시작하며,  
`TODO (assignment)` 기준으로 순차적으로 구현하는 방식입니다.

```bash
flutter pub get
flutter test

---

# 1 DTO 파싱 (데이터 구조 설계)

📁 `lib/features/watchlist/data/dtos/naver_stock_dtos.dart`

가장 먼저 Naver API 응답을 앱에서 사용할 수 있도록 DTO를 설계했습니다.

### 구현 내용

- `NaverAutocompleteItemDto`
  - 검색 자동완성 JSON → DTO 변환
  - 국내 주식 판별 (`isDomesticStock`)
- `NaverRealtimeQuoteDto`
  - 실시간 시세 (현재가, 전일가, 등락률 등)
- `NaverChartMetadataDto`
  - 종목명 / 거래소 정보 매핑
- `NaverHistoricalPriceDto`
  - OHLCV 1일 데이터 파싱
- `NaverHistoricalChartDto`
  - priceInfos 리스트 래핑 구조 처리

### 특징

- `_readString / _readDouble / _readInt` 헬퍼 활용
- null-safe 파싱 구조 유지
- DTO 테스트 4/4 통과

---

# 2 Naver API Client 구현

📁 `lib/features/watchlist/data/clients/naver_domestic_stock_client.dart`

Naver API 3종 + HTML API 1종을 직접 처리하도록 구현했습니다.

---

## 2-1. 검색 API (autocomplete)

- endpoint: `https://ac.stock.naver.com/ac`
- 검색어 기반 종목 리스트 반환
- DTO 변환 후 리스트로 반환

---

## 2-2. 실시간 시세 API

- endpoint: `polling.finance.naver.com/api/realtime`
- 여러 종목 batch 요청 처리
- 결과를 `Map<symbol, Quote>` 형태로 반환

---

## 2-3. 차트 메타데이터 API

- endpoint: `stock.naver.com/api/security/...`
- 종목명 / 거래소 정보 반환

---

## 2-4. 일별 시세 (HTML 파싱)

- endpoint: `finance.naver.com/item/sise_day.naver`

### 핵심 포인트

- JSON이 아닌 HTML 테이블 파싱
- RegExp 기반 row parsing
- pagination (`pgRR`)로 전체 페이지 계산
- 날짜: `yyyyMMdd`로 정규화

---

# 3 Repository (앱 모델 변환 레이어)

📁 `lib/features/watchlist/data/repositories/naver_watchlist_repository.dart`

Client + DTO를 실제 앱에서 사용하는 모델로 변환하는 계층입니다.

---

## 3-1. 종목 검색

- 국내 6자리 종목만 필터링
- 즐겨찾기 상태 반영
- `domestic:{symbol}` 형태 ID 생성

---

## 3-2. 관심종목 목록 조회

- favorite 종목 기준 실시간 + 메타데이터 병합
- 기준 날짜(asOf)에 따른 시세 반영

---

## 3-3. 사용 가능한 날짜 목록

- 거래일 전체 lazy loading
- pagination batch 처리
- 캐시 적용

---

## 3-4. 상세 차트 데이터

- 최근 30거래일 기준 window 생성
- realtime + historical 혼합
- change / volume / candle 계산 포함

---

# 4 검색 UI (Figma 구현)

📁 `search_result_row.dart / search_toast.dart`

---

## 4-1. 검색 결과 Row

- 종목명 + 서브텍스트 2줄 구성
- 검색어 하이라이트 처리
- 하트 UI (Figma slot 크기 맞춤)

---

## 4-2. 토스트 UI

- BackdropFilter 기반 glass 효과
- blur + shadow + border 적용
- 하트 + 체크 아이콘 합성 구조

---

# 5 상태 관리 (Riverpod)

📁 `search_controller.dart`

---

## 핵심 동작

- 즐겨찾기 변경 → 검색 결과 자동 반영
- setQuery 시 현재 favorite 상태 재동기화
- toggleFavorite 시 UI + 상태 즉시 업데이트

---

## UX 추가

- 즐겨찾기 추가 시 토스트 표시
- 제거 시 dismiss 처리

---

# 6 날짜 선택 바텀시트

📁 `watchlist_date_bottom_sheet.dart`

---

- 연 / 월 / 일 picker UI
- 거래일만 selectable
- Navigator.pop으로 선택값 반환

---

# 7 날짜 변경 → 전체 동기화

📁 `watchlist_screen.dart`

---

- 선택 날짜 state 반영
- currentPrice 재계산
- 상세 화면도 동일 기준으로 refresh

---

# 🧪 테스트 결과

<img width="617" height="263" alt="image" src="https://github.com/user-attachments/assets/4f27a001-3ed9-490a-9ded-60c83246614b" />
