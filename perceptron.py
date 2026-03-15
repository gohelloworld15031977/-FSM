import json
import numpy as np
import os

class Perceptron:
    """Простой перцептрон для регрессии (один нейрон)."""
    def __init__(self, n_features, learning_rate=0.01):
        self.weights = np.random.randn(n_features) * 0.01
        self.bias = np.random.randn() * 0.01
        self.learning_rate = learning_rate

    def predict(self, X):
        """Предсказание: w·X + b."""
        return np.dot(self.weights, X) + self.bias

    def train(self, X, y):
        """Одно обновление весов на основе одного примера."""
        pred = self.predict(X)
        error = y - pred
        self.weights += self.learning_rate * error * X
        self.bias += self.learning_rate * error
        return abs(error)

    def train_epoch(self, Xs, ys):
        """Обучение на наборе данных за одну эпоху."""
        total_error = 0.0
        for X, y in zip(Xs, ys):
            total_error += self.train(X, y)
        return total_error / len(ys)

    def save(self, filepath):
        """Сохранить модель в JSON."""
        data = {
            "weights": self.weights.tolist(),
            "bias": float(self.bias),
            "learning_rate": self.learning_rate
        }
        with open(filepath, 'w') as f:
            json.dump(data, f, indent=2)
        print(f"Model saved to {filepath}")

    @classmethod
    def load(cls, filepath):
        """Загрузить модель из JSON."""
        with open(filepath, 'r') as f:
            data = json.load(f)
        n_features = len(data["weights"])
        model = cls(n_features, learning_rate=data["learning_rate"])
        model.weights = np.array(data["weights"])
        model.bias = data["bias"]
        return model


def demo():
    """Демонстрация работы перцептрона."""
    # Генерация синтетических данных: y = 2*x1 + 3*x2 + 1 + шум
    np.random.seed(42)
    n_samples = 100
    Xs = [np.random.randn(2) for _ in range(n_samples)]
    ys = [2 * x[0] + 3 * x[1] + 1 + 0.1 * np.random.randn() for x in Xs]

    # Создание и обучение перцептрона
    perceptron = Perceptron(n_features=2, learning_rate=0.01)
    print("Перцептрон создан. Начальные веса:", perceptron.weights, "bias:", perceptron.bias)

    # Обучение на 10 эпохах
    for epoch in range(10):
        avg_error = perceptron.train_epoch(Xs, ys)
        if epoch % 2 == 0:
            print(f"Эпоха {epoch}: средняя ошибка = {avg_error:.4f}")

    print("Обучение завершено. Веса:", perceptron.weights, "bias:", perceptron.bias)

    # Тестирование на новых данных
    test_X = np.array([1.0, -1.0])
    pred = perceptron.predict(test_X)
    true = 2 * test_X[0] + 3 * test_X[1] + 1
    print(f"Тест: X={test_X}, предсказание={pred:.3f}, истинное значение={true:.3f}")

    # Сохранение модели
    perceptron.save("perceptron_model.json")

    # Загрузка модели
    loaded = Perceptron.load("perceptron_model.json")
    print("Загруженная модель веса:", loaded.weights)


if __name__ == "__main__":
    demo()