package models

import "time"

type Delivery struct {
	ID              int       `json:"id"`
	Cell            int       `json:"cell"`
	SenderName      string    `json:"sender_name"`
	ItemDescription string    `json:"item_description"`
	AddedAt         time.Time `json:"added_at"`
}

type CreateDeliveryRequest struct {
	Cell            int    `json:"cell"`
	SenderName      string `json:"sender_name"`
	ItemDescription string `json:"item_description"`
}

type DeleteDeliveryRequest struct {
	ID int `json:"id"`
}
