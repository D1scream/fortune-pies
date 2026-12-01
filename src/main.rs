use std::{env, error::Error};

use sqlx::PgPool;

#[tokio::main]
async fn main() -> Result<(), Box<dyn Error>> {
    let pool = PgPool::connect(&env::var("DATABASE_URL")?).await?;
    let count: i64 = sqlx::query_scalar("SELECT count(*) FROM pies")
        .fetch_one(&pool)
        .await?;
    println!("{count} pies ready");
    Ok(())
}
