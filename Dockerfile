# STAGE 1

FROM golang:1.25.5-alpine AS builder

# Install swag & sqlc & goose
RUN go install github.com/swaggo/swag/v2/cmd/swag@latest \
    && go install github.com/sqlc-dev/sqlc/cmd/sqlc@latest \
    && go install github.com/pressly/goose/v3/cmd/goose@latest

# Set the working directory inside the container
WORKDIR /app

# Copy the go.mod and go.sum files first to leverage Docker cache
COPY go.mod go.sum ./

# Download all the dependencies
RUN go mod download

COPY . .

# Generate Swagger docs
RUN swag init -g cmd/api/main.go -o ./docs --parseInternal

# Generate SQLC code
RUN sqlc generate

# Build api
RUN go build -o ./api cmd/api/main.go

# Build seed file
RUN go build -o ./seed cmd/seed/main.go

# STAGE 2

FROM debian:bookworm-slim AS final

WORKDIR /app

# Copy binary and docs
COPY --from=builder /app/api .
COPY --from=builder /app/seed .
COPY --from=builder /app/docs ./docs

EXPOSE 9000

CMD ["./api"]