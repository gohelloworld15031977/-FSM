using SQLite
using DataFrames
using JSON3
using Dates
using DBInterface

function init_database()
    db_path = "fsm_db.sqlite"
    db = SQLite.DB(db_path)
    # Создаём таблицу, если не существует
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
    # Проверяем, есть ли записи
    df = DBInterface.execute(db, "SELECT COUNT(*) as cnt FROM fsm_states") |> DataFrame
    cnt = df[1, :cnt]
    if cnt == 0
        SQLite.execute(db, "INSERT INTO fsm_states (current_state, value) VALUES ('S1', 0.0)")
        println("Initial state S1 inserted.")
    end
    SQLite.close(db)
end

function get_current_state(db)
    df = DBInterface.execute(db, "SELECT current_state, value FROM fsm_states ORDER BY id DESC LIMIT 1") |> DataFrame
    if nrow(df) == 0
        error("No state found")
    end
    current_state = df[1, :current_state]
    value = df[1, :value]
    return current_state, value
end

function set_next_state(db, next_state, next_value)
    SQLite.execute(db, "INSERT INTO fsm_states (current_state, value) VALUES (?, ?)", (next_state, next_value))
end

function state_s1_json(db, current_value)
    println("State S1 (JSON): Creating JSON data...")
    # Создаём JSON файл с текущими данными
    data = Dict(
        "state" => "S1",
        "value" => current_value,
        "timestamp" => now()
    )
    json_path = "state_s1.json"
    open(json_path, "w") do f
        JSON3.write(f, data)
    end
    println("  -> JSON saved to $json_path")
    return current_value
end

function state_s2_julia(db, current_value)
    println("State S2 (Julia): Performing calculations...")
    # Вызываем julia_calc.jl (можно было бы inline, но для простоты запустим как отдельный скрипт)
    include("julia_calc.jl")
    # После выполнения julia_calc.jl создан state_transition.json
    json_path = "state_transition.json"
    if isfile(json_path)
        data = JSON3.read(read(json_path, String))
        next_value = data.next_value
        println("  -> Calculated next value: $next_value")
        return next_value
    else
        return current_value + 1.0
    end
end

function state_s3_python(db, current_value)
    println("State S3 (Python): Processing data...")
    # Вызываем Python скрипт
    if Sys.iswindows()
        run(`python python_process.py`)
    else
        run(`python3 python_process.py`)
    end
    # Python скрипт читает state_transition.json и создаёт state_processed.json
    json_path = "state_processed.json"
    if isfile(json_path)
        data = JSON3.read(read(json_path, String))
        processed_value = get(data, :next_value_rounded, current_value)
        println("  -> Processed value: $processed_value")
        return processed_value
    else
        return current_value
    end
end

function state_s4_sqlite(db, current_value)
    println("State S4 (SQLite): Saving to database...")
    # Просто сохраняем текущее значение в новую запись (уже делается в set_next_state)
    println("  -> Value $current_value saved.")
    return current_value
end

function main()
    println("=== Finite State Machine A1 (S1=JSON, S2=Julia, S3=Python, S4=SQLite) ===")
    println("1. Initializing database...")
    init_database()

    db_path = "fsm_db.sqlite"
    db = SQLite.DB(db_path)

    # Получаем текущее состояние
    current_state, current_value = get_current_state(db)
    println("2. Current state: $current_state, value: $current_value")

    # Выполняем действие в зависимости от состояния
    if current_state == "S1"
        new_value = state_s1_json(db, current_value)
        # Определяем следующее состояние из S1 на основе значения (простой цикл)
        # Используем остаток от деления на 3
        idx = Int(floor(current_value)) % 3
        if idx == 0
            next_state = "S2"
        elseif idx == 1
            next_state = "S3"
        else
            next_state = "S4"
        end
    elseif current_state == "S2"
        new_value = state_s2_julia(db, current_value)
        next_state = "S1"
    elseif current_state == "S3"
        new_value = state_s3_python(db, current_value)
        next_state = "S1"
    elseif current_state == "S4"
        new_value = state_s4_sqlite(db, current_value)
        next_state = "S1"
    else
        error("Unknown state: $current_state")
    end

    # Переходим к следующему состоянию
    set_next_state(db, next_state, new_value)
    println("3. Transitioned to state $next_state with value $new_value")

    SQLite.close(db)
    println("=== Cycle completed ===")
end

main()