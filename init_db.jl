using SQLite
using DataFrames

# Создаём базу данных (файл)
db_path = "fsm_db.sqlite"
db = SQLite.DB(db_path)

# Создаём таблицу состояний автомата
SQLite.execute(
    db,
    """
CREATE TABLE IF NOT EXISTS fsm_states (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    current_state TEXT NOT NULL,
    value REAL,
    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
)
"""
)

# Вставляем начальное состояние S1 (JSON), если таблица пуста
res = SQLite.execute(db, "SELECT COUNT(*) as cnt FROM fsm_states")
cnt = res[1][1]  # первый элемент первого ряда
if cnt == 0
    SQLite.execute(db, "INSERT INTO fsm_states (current_state, value) VALUES ('S1', 0.0)")
    println("Initial state S1 inserted.")
else
    println("Database already contains data.")
end

SQLite.close(db)
println("Database initialized at $db_path")