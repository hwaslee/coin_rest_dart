import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:async';


final Map<String, Map<String, dynamic>> coinsData = {};

Map<String, dynamic>? getCoinData(String key) {
  Map<String, dynamic>? coinData = coinsData?[key];
  if (coinData == null) {
    coinData = {
      "TX_Time": "000000-000000",
      "Current_Price": 0.0,
      "Prev_Price": 0.0,
      "Down_Count": 0,
      "Down_Percent": 0.0
    };
  }
  return coinData;
}

void updateCoinData(coin, tx_time, current_price, prev_price, down_count, down_percent) {
  coinsData[coin] = {
    "TX_Time": tx_time,
    "Current_Price": current_price,
    "Prev_Price": prev_price,
    "Down_Count": down_count,
    "Down_Percent": down_percent
  };
  String result = printOutPrice(coin);
}

// 디버깅을 위한 출력 메서드 (선택 사항)
String printOutPrice(String coin) {
  Map<String, dynamic>? coinData = coinsData[coin];
  // return '$coin, time: ${coinData?["TX_Time"]}, price: ${coinData?["Current_Price"]} <-- prev: ${coinData?["Prev_Price"]}, '
  //     'down:${coinData?["Down_Count"]}, down_percent: ${coinData?["Down_Percent"].toStringAsFixed(2)}%';
  return '$coin, ${coinData?["TX_Time"]}, ${coinData?["Current_Price"]} <-- ${coinData?["Prev_Price"]}, '
      '${coinData?["Down_Count"]}, ${coinData?["Down_Percent"].toStringAsFixed(2)}%';
}


void main() async {
  print("starting...");
  int down_threshold = 5;       // 5 times
  double percent_threshold = 1; // 1%
  List<String> target_coins = ["KRW-XRP", "KRW-ETH"];  // ["KRW-XRP", "KRW-ETH", "KRW-SOL", "KRW-LINK"];

  // 작업주기 설정
  const duration = Duration(seconds: 60);
  // 주기마다 콜백 함수를 실행하는 타이머 생성
  Timer.periodic(duration, (Timer t) async {
    // 실제 GET 요청을 수행하는 함수 호출
    await fetchCurrentPrice(target_coins, down_threshold, percent_threshold);
    // 만약 멈추고 싶다면: t.cancel();
  });
}

// 데이터를 가져오는 비동기 함수
Future<void> fetchCurrentPrice(List<String> target_coins, int down_threshold, double percent_threshold) async {
  String tx_time = "";
  for (var target_coin in target_coins) {
    // 1. 요청할 URL 정의
    final url = Uri.parse(
        'https://api.upbit.com/v1/ticker?markets=' + target_coin);

    try {
      // 2. GET 요청 보내기
      final response = await http.get(url);

      // 3. 응답 상태 코드 확인
      if (response.statusCode == 200) {
        Map<String, dynamic>? coinData = getCoinData(target_coin)!;

        // 4. 응답 본문 (Body)을 문자열로 가져옴
        String responseBodyString = response.body;
        // 5. JSON 문자열을 List 객체로 디코드 - [0] 객체는 Dart Map 구조
        final List<dynamic> currPriceMap = jsonDecode(responseBodyString);

        // 데이터가 초기화 상태이면, 현재 가격으로 설정
        tx_time = currPriceMap[0]['trade_date_kst'] + "-" + currPriceMap[0]['trade_time_kst'];
        if (coinData?["Prev_Price"]==0.0) {
          updateCoinData(target_coin, tx_time, currPriceMap[0]['trade_price'], currPriceMap[0]['trade_price'], 0, 0.0);
          continue;
        }
        else {
          double change = 0;
          int down_count = 0;
          double down_percent = 0;

          coinData["Prev_Price"] = coinData["Current_Price"];
          coinData["Current_Price"] = currPriceMap[0]['trade_price'];
          if(coinData["Current_Price"] < coinData["Prev_Price"]) {
            down_count = coinData["Down_Count"] + 1;
            change = (coinData["Current_Price"] - coinData["Prev_Price"]) / coinData["Prev_Price"] * 100;
            down_percent = coinData["Down_Percent"] + change;
          }
          else if(coinData["Current_Price"] > coinData["Prev_Price"]) {
            down_count = 0;
            down_percent = 0;
          }

          if(down_count >= down_threshold) {
            print("********* $target_coin, ALARM: 연속 횟수 초과 하락 발생");
            down_count = 0;
            down_percent = 0.0;
          }
          if(down_percent.abs() >= percent_threshold) {
            print("********* $target_coin, ALARM: 하락폭 초과 하락 발생");
            down_percent = 0.0;
          }
          updateCoinData(target_coin, tx_time, coinData["Current_Price"], coinData["Prev_Price"], down_count, down_percent);
        }
        String result = printOutPrice(target_coin);
        print("$result");
      } else {
        // 통신 실패 (예: 404 Not Found, 500 Internal Server Error 등)
        print('❌ HTTP GET 요청 실패:');
        print('Coin명: $target_coin, 상태코드: ${response.statusCode}, 오류: ${response
            .body}');
      }
    } catch (e) {
      print('🚨 요청 중 예외 발생: $e');
    }
  }
}

