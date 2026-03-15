using SQLite
using DataFrames
using JSON3
using Dates
include("perceptron.jl")
using .PerceptronModule

function prepare_training_data(db)
    # Получаем историю значений из БД
    df = DBInterface.execute(db, "SELECT value FROM fsm_states ORDER BY id") |> DataFrame
    if nrow(df) < 2
        return nothing, nothing
    end
    values = df[:, :value]
    # Создаём признаки: предыдущее значение
    Xs = []
    ys = []
    for i in 1:length(values)-1
        push!(Xs, [values[i]])
        push!(ys, values[i+1])
    end
    return Xs, ys
end

function train_or_load_perceptron(db, current_value)
    model_path = "perceptron_model.json"
    if isfile(model_path)
        println("Загружаем модель перцептрона из $model_path")
        p = PerceptronModule.load_model(model_path)
    else
        println("Создаём новый перцептрон")
        p = PerceptronModule.Perceptron(1, learning_rate=0.01)
        # Обучаем на исторических данных
        Xs, ys = prepare_training_data(db)
        if Xs !== nothing
            println("Обучение на $(length(Xs)) примерах...")
            for epoch in 1:50
                avg_err = PerceptronModule.train_epoch!(p, Xs, ys)
                if epoch % 10 == 0
                    println("  Эпоха $epoch, средняя ошибка: $avg_err")
                end
            end
            PerceptronModule.save_model(p, model_path)
        end
    end
    return p
end

function compute_next_state_with_perceptron(current_state, current_value, perceptron)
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
    # Предсказываем следующее значение с помощью перцептрона
    next_value = PerceptronModule.predict(perceptron, [current_value])
    # Добавляем небольшую случайность для разнообразия
    next_value += 0.1 * randn()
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

    # Инициализируем/обучаем перцептрон
    perceptron = train_or_load_perceptron(db, current_value)

    # Вычисляем следующее состояние и значение с помощью перцептрона
    next_state, next_value = compute_next_state_with_perceptron(current_state, current_value, perceptron)

    # Сохраняем промежуточные данные в JSON для передачи в Python
    data = Dict(
        "current_state" => current_state,
        "current_value" => current_value,
        "next_state" => next_state,
        "next_value" => next_value,
        "timestamp" => now(),
        "model_used" => "perceptron"
    )
    json_path = "state_transition.json"
    open(json_path, "w") do f
        JSON3.write(f, data)
    end
    println("Data written to $json_path")
    println("Predicted next value: $next_value")

    SQLite.close(db)
end

main()