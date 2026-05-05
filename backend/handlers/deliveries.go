package handlers

import (
	"encoding/json"
	"net/http"

	"backend/db"
	"backend/middleware"
	"backend/models"
)

func Deliveries(w http.ResponseWriter, r *http.Request) {
	switch r.Method {
	case http.MethodGet:
		listDeliveries(w, r)
	case http.MethodPost:
		createDelivery(w, r)
	case http.MethodDelete:
		deleteDelivery(w, r)
	default:
		http.Error(w, "method not allowed", http.StatusMethodNotAllowed)
	}
}

func listDeliveries(w http.ResponseWriter, r *http.Request) {
	userID := r.Context().Value(middleware.UserIDKey).(int)
	rows, err := db.DB.Query(
		"SELECT id, cell, sender_name, item_description, added_at FROM deliveries WHERE user_id = $1 ORDER BY cell",
		userID,
	)
	if err != nil {
		http.Error(w, "server error", http.StatusInternalServerError)
		return
	}
	defer rows.Close()

	var items []models.Delivery
	for rows.Next() {
		var d models.Delivery
		if err := rows.Scan(&d.ID, &d.Cell, &d.SenderName, &d.ItemDescription, &d.AddedAt); err != nil {
			http.Error(w, "server error", http.StatusInternalServerError)
			return
		}
		items = append(items, d)
	}
	if items == nil {
		items = []models.Delivery{}
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(items)
}

func createDelivery(w http.ResponseWriter, r *http.Request) {
	userID := r.Context().Value(middleware.UserIDKey).(int)

	var req models.CreateDeliveryRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "invalid request", http.StatusBadRequest)
		return
	}
	if req.Cell == 0 || req.SenderName == "" || req.ItemDescription == "" {
		http.Error(w, "cell, sender_name and item_description are required", http.StatusBadRequest)
		return
	}

	var d models.Delivery
	err := db.DB.QueryRow(
		`INSERT INTO deliveries (user_id, cell, sender_name, item_description)
		 VALUES ($1, $2, $3, $4)
		 RETURNING id, cell, sender_name, item_description, added_at`,
		userID, req.Cell, req.SenderName, req.ItemDescription,
	).Scan(&d.ID, &d.Cell, &d.SenderName, &d.ItemDescription, &d.AddedAt)
	if err != nil {
		http.Error(w, "server error", http.StatusInternalServerError)
		return
	}

	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(http.StatusCreated)
	json.NewEncoder(w).Encode(d)
}

func deleteDelivery(w http.ResponseWriter, r *http.Request) {
	userID := r.Context().Value(middleware.UserIDKey).(int)

	var req models.DeleteDeliveryRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.ID == 0 {
		http.Error(w, "invalid request", http.StatusBadRequest)
		return
	}

	res, err := db.DB.Exec(
		"DELETE FROM deliveries WHERE id = $1 AND user_id = $2",
		req.ID, userID,
	)
	if err != nil {
		http.Error(w, "server error", http.StatusInternalServerError)
		return
	}
	if n, _ := res.RowsAffected(); n == 0 {
		http.Error(w, "delivery not found", http.StatusNotFound)
		return
	}

	w.WriteHeader(http.StatusNoContent)
}
