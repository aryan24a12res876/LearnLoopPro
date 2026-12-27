FROM dart:3.14.5
WORKDIR /app
COPY pubspec.* ./
RUN dart pub get
COPY . .
EXPOSE 8082
CMD ["dart","bin/main.dart","--mode","production"]
