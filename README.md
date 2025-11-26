A sample command-line application with an entrypoint in `bin/`, library code
in `lib/`, and example unit test in `test/`.

dart application 생성하는 방법
1. 프로젝트를 만들고 싶은 디렉터리로 이동합니다.
2. 다음 명령어를 입력하여 순수 Dart 콘솔 애플리케이션 프로젝트를 생성합니다. (이 명령은 Dart SDK가 시스템 PATH에 설정되어 있어야 작동합니다.)
   Bash
   $> dart create -t console my_dart_app
3. 프로젝트 구조가 생송 후 Open되면 bin/my_dart_app.dart 파일을 Run