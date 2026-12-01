use std::{env, error::Error, net::SocketAddr};

use axum::{
    Json, Router,
    extract::State,
    http::StatusCode,
    response::{IntoResponse, Response},
    routing::get,
};
use chrono::{DateTime, Utc};
use serde::Serialize;
use sqlx::PgPool;
use uuid::Uuid;

#[derive(Serialize, sqlx::FromRow)]
struct Pie {
    id: Uuid,
    prediction: String,
    created_at: DateTime<Utc>,
}

#[tokio::main]
async fn main() -> Result<(), Box<dyn Error>> {
    let bind_addr: SocketAddr = env::var("APP_ADDR")?.parse()?;
    let pool = PgPool::connect(&env::var("DATABASE_URL")?).await?;
    let app = Router::new().route("/pie", get(get_pie)).with_state(pool);
    let listener = tokio::net::TcpListener::bind(bind_addr).await?;

    axum::serve(listener, app).await?;
    Ok(())
}

async fn get_pie(State(pool): State<PgPool>) -> Response {
    match random_pie(&pool).await {
        Ok(Some(pie)) => Json(pie).into_response(),
        Ok(None) => StatusCode::NOT_FOUND.into_response(),
        Err(_) => StatusCode::INTERNAL_SERVER_ERROR.into_response(),
    }
}

async fn random_pie(pool: &PgPool) -> Result<Option<Pie>, sqlx::Error> {
    sqlx::query_as("SELECT id, prediction, created_at FROM pies ORDER BY random() LIMIT 1")
        .fetch_optional(pool)
        .await
}
