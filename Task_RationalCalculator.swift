import Playgrounds

enum CalculatorError: Error {
    case zeroDenominator
    case divisionByZero
    case numberTooLarge
    case invalidExpression
}

// раціональне число
final class Rational: Comparable, CustomStringConvertible {
    let numerator: Int64
    let denominator: Int64

    convenience init(_ numerator: Int32, _ denominator: Int32) throws {
        try self.init(
            rawNumerator: Int64(numerator),
            rawDenominator: Int64(denominator)
        )
    }

    private init(
        rawNumerator: Int64,
        rawDenominator: Int64
    ) throws {
        guard rawDenominator != 0 else {
            throw CalculatorError.zeroDenominator
        }

        var n = rawNumerator
        var d = rawDenominator

        // знак зберігаємо в чисельнику
        if d < 0 {
            n = -n
            d = -d
        }

        // знаходимо найбільший спільний дільник
        var a = abs(n)
        var b = d

        while b != 0 {
            let remainder = a % b
            a = b
            b = remainder
        }

        // скорочуємо дріб
        n /= a
        d /= a

        guard n >= Int64(Int32.min),
              n <= Int64(Int32.max),
              d <= Int64(Int32.max) else {
            throw CalculatorError.numberTooLarge
        }

        numerator = n
        denominator = d
    }

    func adding(_ other: Rational) throws -> Rational {
        let n = numerator * other.denominator
              + other.numerator * denominator
        let d = denominator * other.denominator

        return try Rational(rawNumerator: n, rawDenominator: d)
    }

    func subtracting(_ other: Rational) throws -> Rational {
        let n = numerator * other.denominator
              - other.numerator * denominator
        let d = denominator * other.denominator

        return try Rational(rawNumerator: n, rawDenominator: d)
    }

    func multiplying(_ other: Rational) throws -> Rational {
        let n = numerator * other.numerator
        let d = denominator * other.denominator

        return try Rational(rawNumerator: n, rawDenominator: d)
    }

    func dividing(_ other: Rational) throws -> Rational {
        guard other.numerator != 0 else {
            throw CalculatorError.divisionByZero
        }

        let n = numerator * other.denominator
        let d = denominator * other.numerator

        return try Rational(rawNumerator: n, rawDenominator: d)
    }

    // створюємо окремий об’єкт із тим самим значенням
    func copy() throws -> Rational {
        return try Rational(
            rawNumerator: numerator,
            rawDenominator: denominator
        )
    }

    // порівняння дробів
    static func == (left: Rational, right: Rational) -> Bool {
        return left.numerator == right.numerator
            && left.denominator == right.denominator
    }

    static func < (left: Rational, right: Rational) -> Bool {
        return left.numerator * right.denominator
             < right.numerator * left.denominator
    }

    // рядкове представлення дробу
    var description: String {
        return "\(numerator)/\(denominator)"
    }
}

// калькулятор із шаблоном singleton
final class Calculator: Sendable {
    static let shared = Calculator()

    private init() {}

    // методи класу для додавання та віднімання
    static func add(_ a: Rational, _ b: Rational) throws -> Rational {
        return try a.adding(b)
    }

    static func subtract(_ a: Rational, _ b: Rational) throws -> Rational {
        return try a.subtracting(b)
    }

    // методи екземпляра для множення та ділення
    func multiply(_ a: Rational, _ b: Rational) throws -> Rational {
        return try a.multiplying(b)
    }

    func divide(_ a: Rational, _ b: Rational) throws -> Rational {
        return try a.dividing(b)
    }

    func calculate(
        numbers: [Rational],
        operators: [String]
    ) throws -> Rational {
        guard !numbers.isEmpty,
              numbers.count == operators.count + 1 else {
            throw CalculatorError.invalidExpression
        }

        for sign in operators {
            guard ["+", "-", "*", "/"].contains(sign) else {
                throw CalculatorError.invalidExpression
            }
        }

        var values = numbers
        var signs = operators
        var index = 0

        // спочатку множення та ділення зліва направо
        while index < signs.count {
            let sign = signs[index]

            if sign == "*" || sign == "/" {
                let result: Rational

                if sign == "*" {
                    result = try multiply(values[index], values[index + 1])
                } else {
                    result = try divide(values[index], values[index + 1])
                }

                values[index] = result
                values.remove(at: index + 1)
                signs.remove(at: index)
            } else {
                index += 1
            }
        }

        // потім додавання та віднімання зліва направо
        var result = values[0]

        for index in signs.indices {
            if signs[index] == "+" {
                result = try Calculator.add(result, values[index + 1])
            } else {
                result = try Calculator.subtract(result, values[index + 1])
            }
        }

        return result
    }
}

#Playground {
    do {
        let calculator = Calculator.shared
        let secondCalculator = Calculator.shared

        print("Singleton:", calculator === secondCalculator)

        let a = try Rational(1, 2)
        let b = try Rational(3, 4)
        let c = try Rational(2, 3)

        // чотири арифметичні операції
        print("1/2 + 3/4 =", try Calculator.add(a, b))
        print("1/2 - 3/4 =", try Calculator.subtract(a, b))
        print("1/2 * 3/4 =", try calculator.multiply(a, b))
        print("1/2 / 3/4 =", try calculator.divide(a, b))

        // перевірка пріоритету операцій
        let result1 = try calculator.calculate(
            numbers: [a, b, c],
            operators: ["+", "*"]
        )

        let result2 = try calculator.calculate(
            numbers: [a, b, c],
            operators: ["-", "/"]
        )

        print("1/2 + 3/4 * 2/3 =", result1)
        print("1/2 - 3/4 / 2/3 =", result2)

        // порівняння
        let equalNumber = try Rational(2, 4)

        print("1/2 == 2/4:", a == equalNumber)
        print("1/2 < 3/4:", a < b)
        print("3/4 > 1/2:", b > a)

        // копіювання
        let copied = try a.copy()

        print("Копія:", copied)
        print("Значення однакові:", a == copied)
        print("Об’єкти різні:", a !== copied)

        // від’ємний знаменник і скорочення
        let negative = try Rational(2, -4)
        print("2/(-4) =", negative)

        // перевірка ділення на нуль
        do {
            let zero = try Rational(0, 1)
            let result = try calculator.divide(a, zero)
            print(result)
        } catch {
            print("Ділення на нуль заборонено")
        }

        // перевірка нульового знаменника
        do {
            let invalid = try Rational(1, 0)
            print(invalid)
        } catch {
            print("Знаменник не може дорівнювати нулю")
        }
    } catch {
        print("Помилка:", error)
    }
}
