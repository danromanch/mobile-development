package main

import (
	"log"
	"net/http"
	"os"
	"time"

	"backend/db"
	"backend/handlers"
	"backend/middleware"
	"backend/sensor"
)

func cors(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Access-Control-Allow-Origin", "*")
		w.Header().Set("Access-Control-Allow-Methods", "GET, POST, DELETE, OPTIONS")
		w.Header().Set("Access-Control-Allow-Headers", "Content-Type, Authorization")
		if r.Method == http.MethodOptions {
			w.WriteHeader(http.StatusOK)
			return
		}
		next.ServeHTTP(w, r)
	})
}

func main() {
	dbURL := os.Getenv("DB_URL")
	if dbURL == "" {
		dbURL = "postgres://postgres:password@localhost:5432/appdb?sslmode=disable"
	}

	for i := 0; i < 10; i++ {
		if err := db.Init(dbURL); err == nil {
			break
		}
		log.Printf("DB not ready, retrying (%d/10)…", i+1)
		time.Sleep(2 * time.Second)
		if i == 9 {
			log.Fatal("could not connect to database after 10 attempts")
		}
	}
	defer db.Close()

	if err := db.Migrate(); err != nil {
		log.Fatal("migration error:", err)
	}

	mux := http.NewServeMux()
	mux.HandleFunc("/api/register", handlers.Register)
	mux.HandleFunc("/api/login", handlers.Login)
	mux.Handle("/api/deliveries", middleware.Auth(http.HandlerFunc(handlers.Deliveries)))

	sensor.Start()

	log.Println("Server listening on :8080")
	log.Fatal(http.ListenAndServe(":8080", cors(mux)))
}
