package db

import (
	"database/sql"

	_ "github.com/lib/pq"
)

var DB *sql.DB

func Init(url string) error {
	var err error
	DB, err = sql.Open("postgres", url)
	if err != nil {
		return err
	}
	return DB.Ping()
}

func Close() {
	if DB != nil {
		DB.Close()
	}
}

func Migrate() error {
	_, err := DB.Exec(`
		CREATE TABLE IF NOT EXISTS users (
			id         SERIAL PRIMARY KEY,
			name       VARCHAR(255) NOT NULL,
			email      VARCHAR(255) UNIQUE NOT NULL,
			password   VARCHAR(255) NOT NULL,
			created_at TIMESTAMP DEFAULT NOW()
		);
		CREATE TABLE IF NOT EXISTS deliveries (
			id               SERIAL PRIMARY KEY,
			user_id          INT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
			cell             INT NOT NULL,
			sender_name      VARCHAR(255) NOT NULL,
			item_description TEXT NOT NULL DEFAULT '',
			added_at         TIMESTAMP DEFAULT NOW()
		);
	`)
	return err
}
