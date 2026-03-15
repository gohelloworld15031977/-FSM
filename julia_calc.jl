using SQLite
using DataFrames
using JSON3

function compute_next_state(current_state, current_value)
    # Определяем следующее состояние по циклу S1 -> S2 -> S3 -> S4 -> S1
    next_state = if current_state == "S1"
        "S2"
    elseif current_state == "S2"
        "S3"
    elseif current_state == "S3"
        "S4"
    elseif current_state == "S4"
        "S1"
    else
        "S1"
    end
    # Вычисляем новое значение: увеличиваем на 1 и добавляем синус
    next_value = current_value + 1.0 + sin(current_value)
    return next_state, next_value
end

function main()
    db_path = "fsm_db.sqlite"
    db = SQLite.DB(db_path)

    # Получаем последнее состояние
    df = DBInterface.execute(db, "SELECT * FROM fsm_states ORDER BY id DESC LIMIT 1") |> DataFrame
    if nrow(df) == 0
        error("No state found in database")
    end
    current_state = df[1, :current_state]
    current_value = df[1, :value]
    println("Current state: $current_state, value: $current_value")

    # Вычисляем следующее состояние и значение
    next_state, next_value = compute_next_state(current_state, current_value)

    # Сохраняем промежуточные данные в JSON для передачи в Python (если нужно)
    data = Dict(
        "current_state" => current_state,
        "current_value" => current_value,
        "next_state" => next_state,
        "next_value" => next_value,
        "timestamp" => now()
    )
    json_path = "state_transition.json"
    open(json_path, "w") do f
        JSON3.write(f, data)
    end
    println("Data written to $json_path")

    # Обновляем состояние в БД (пока не переходим, переход сделает run_fsm)
    # SQLite.execute(db, "INSERT INTO fsm_states (current_state, value) VALUES (?, ?)", (next_state, next_value))

    SQLite.close(db)
end

main()