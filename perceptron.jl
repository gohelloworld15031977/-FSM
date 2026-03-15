module PerceptronModule

export Perceptron, train!, predict, save_model, load_model

using LinearAlgebra
using Random
using JSON3

struct Perceptron
    weights::Vector{Float64}
    bias::Float64
    learning_rate::Float64
    function Perceptron(n_features::Int; learning_rate=0.01)
        # Инициализация небольшими случайными значениями
        weights = randn(n_features) * 0.01
        bias = randn() * 0.01
        new(weights, bias, learning_rate)
    end
end

function predict(p::Perceptron, X::Vector{Float64})
    # Вычисление выхода: w·x + b
    dot(p.weights, X) + p.bias
end

function train!(p::Perceptron, X::Vector{Float64}, y::Float64)
    # Предсказание
    pred = predict(p, X)
    # Ошибка
    error = y - pred
    # Обновление весов и смещения
    p.weights .+= p.learning_rate .* error .* X
    p.bias += p.learning_rate * error
    return error
end

function train_epoch!(p::Perceptron, Xs::Vector{Vector{Float64}}, ys::Vector{Float64})
    total_error = 0.0
    for (X, y) in zip(Xs, ys)
        total_error += abs(train!(p, X, y))
    end
    return total_error / length(ys)
end

function save_model(p::Perceptron, filepath::String)
    data = Dict(
        "weights" => p.weights,
        "bias" => p.bias,
        "learning_rate" => p.learning_rate
    )
    open(filepath, "w") do f
        JSON3.write(f, data)
    end
    println("Model saved to $filepath")
end

function load_model(filepath::String)
    data = JSON3.read(read(filepath, String))
    weights = data.weights
    bias = data.bias
    learning_rate = data.learning_rate
    p = Perceptron(length(weights); learning_rate=learning_rate)
    p.weights = weights
    p.bias = bias
    return p
end

end # module