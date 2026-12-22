# frozen_string_literal: true

RecordingStudioShareable::Engine.routes.draw do
  get "sheet", to: "sheets#show", as: :sheet
  get "images", to: "images#show", as: :image
  get "images/download", to: "images#download", as: :download_image
  root "home#index"
end
