package sensor

import (
	"fmt"
	"log"
	"math/rand"
	"time"

	mqtt "github.com/eclipse/paho.mqtt.golang"
)

const (
	broker = "tcp://broker.hivemq.com:1883"
	topic  = "sensor/temperature"
)

func Start() {
	opts := mqtt.NewClientOptions().
		AddBroker(broker).
		SetClientID(fmt.Sprintf("smartbox-sensor-%d", time.Now().UnixNano())).
		SetCleanSession(true).
		SetAutoReconnect(true)

	client := mqtt.NewClient(opts)
	if token := client.Connect(); token.Wait() && token.Error() != nil {
		log.Printf("[sensor] MQTT connect error: %v — retrying in background", token.Error())
	} else {
		log.Println("[sensor] MQTT connected, publishing temperature every 3s")
	}

	go func() {
		for {
			if client.IsConnected() {
				temp := 18.0 + rand.Float64()*12.0
				payload := fmt.Sprintf("%.1f", temp)
				client.Publish(topic, 0, false, payload)
			}
			time.Sleep(3 * time.Second)
		}
	}()
}
