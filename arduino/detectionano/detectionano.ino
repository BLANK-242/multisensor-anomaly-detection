#include <DHT.h>
DHT dht(2, DHT22);

void setup() {
  Serial.begin(9600);
  dht.begin();
}

void loop() {
  Serial.print(dht.readTemperature(), 1);
  Serial.print(",");
  Serial.print(dht.readHumidity(), 1);
  Serial.print(",");
  Serial.println(analogRead(A0));
  delay(2000);
}