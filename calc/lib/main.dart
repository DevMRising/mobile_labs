import 'dart:math' as math;

import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Calculator',
      theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: Colors.black),
      home: const MyHomePage(title: 'Calculator'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  static const _operatorKeys = {'÷', '×', '-', '+'};
  static const _keyRows = [
    ['C', '±', '%', '÷'],
    ['7', '8', '9', '×'],
    ['4', '5', '6', '-'],
    ['1', '2', '3', '+'],
    ['0', '.', '='],
    ['sin', 'cos', '!'],
  ];

  String _expression = '';
  String _result = '0';
  bool _hasEvaluated = false;
  bool _hasError = false;
  bool _lastActionWasUnary = false;

  void _onKeyPressed(String key) {
    setState(() {
      if (key == 'C') {
        _clear();
      } else if (key == '=') {
        _evaluate();
      } else if (key == '±') {
        _toggleSign();
      } else if (key == '%') {
        _applyPercent();
      } else if (key == 'sin' || key == 'cos' || key == '!') {
        _applyUnaryFunction(key);
      } else if (_operatorKeys.contains(key)) {
        _enterOperator(key);
      } else if (key == '.') {
        _enterDecimal();
      } else {
        _enterDigit(key);
      }
    });
  }

  void _clear() {
    _expression = '';
    _result = '0';
    _hasEvaluated = false;
    _hasError = false;
    _lastActionWasUnary = false;
  }

  void _enterDigit(String digit) {
    if (_hasError || _hasEvaluated) {
      _clear();
    }

    _expression += digit;
    final start = _currentNumberStart();
    _result = _expression.substring(start);
  }

  void _enterDecimal() {
    if (_hasError || _hasEvaluated) {
      _clear();
    }

    if (_expression.isEmpty ||
        _operatorKeys.contains(_expression.substring(_expression.length - 1))) {
      _expression += '0.';
    } else {
      final start = _currentNumberStart();
      if (!_expression.substring(start).contains('.')) {
        _expression += '.';
      }
    }

    final start = _currentNumberStart();
    _result = _expression.substring(start);
  }
  void _enterOperator(String operator) {
    if (_hasError) {
      _clear();
    }
    if (_hasEvaluated) {
      if (!_lastActionWasUnary) {
        _expression = _result;
      }
      _hasEvaluated = false;
      _lastActionWasUnary = false;
    }
    if (_expression.isEmpty) {
      if (operator == '-') {
        _expression = operator;
      }
      return;
    }

    final last = _expression.substring(_expression.length - 1);
    if (_operatorKeys.contains(last)) {
      if (_expression.length == 1 && last == '-') {
        if (operator != '-') {
          _expression = operator;
        }
      } else {
        _expression =
            _expression.substring(0, _expression.length - 1) + operator;
      }
      return;
    }

    _expression += operator;
  }

  void _toggleSign() {
    if (_hasError) {
      _clear();
    }
    if (_expression.isEmpty) {
      _expression = '-';
      return;
    }
    if (_hasEvaluated) {
      _result = _formatNumber(-_parseResult());
      _expression = _result;
      _hasEvaluated = true;
      _lastActionWasUnary = false;
      return;
    }

    final last = _expression.substring(_expression.length - 1);
    if (_operatorKeys.contains(last)) {
      if (last == '-') {
        return;
      }
      _expression += '-';
      return;
    }

    final start = _currentOperandStart();
    final number = _expression.substring(start);
    if (number.startsWith('-')) {
      _expression = _expression.replaceRange(start, start + 1, '');
    } else {
      _expression = _expression.replaceRange(start, start, '-');
    }
    _result = _formatNumber(-double.parse(_result));
  }

  void _applyPercent() {
    if (_hasError) {
      _clear();
    }
    if (_hasEvaluated) {
      _expression = _result;
      _hasEvaluated = false;
      _lastActionWasUnary = false;
    }
    if (_expression.isEmpty ||
        _operatorKeys.contains(_expression.substring(_expression.length - 1))) {
      return;
    }

    final start = _currentOperandStart();
    final number = _ExpressionParser(_expression.substring(start)).parse();
    final percent = _formatNumber(number / 100);
    _expression = _expression.replaceRange(start, _expression.length, percent);
    _result = percent;
  }

  void _applyUnaryFunction(String function) {
    if (_hasError) {
      _clear();
    }
    if (_hasEvaluated) {
      if (!_lastActionWasUnary) {
        _expression = _result;
      }
      _hasEvaluated = false;
      _lastActionWasUnary = false;
    }
    if (_expression.isEmpty) {
      _expression = _result;
    }

    final last = _expression.substring(_expression.length - 1);
    if (_operatorKeys.contains(last)) {
      return;
    }

    try {
      final start = _currentOperandStart();
      final operand = _expression.substring(start);
      final value = _ExpressionParser(operand).parse();
      final result = switch (function) {
        'sin' => math.sin(value),
        'cos' => math.cos(value),
        _ => _factorial(value),
      };
      if (!result.isFinite) {
        throw const FormatException('Result is not finite');
      }

      final replacement = function == '!' ? '$operand!' : '$function($operand)';
      _expression = _expression.replaceRange(start, _expression.length, replacement);
      _result = _formatNumber(result);
      _hasEvaluated = true;
      _lastActionWasUnary = true;
    } on FormatException {
      _result = 'Error';
      _hasError = true;
      _hasEvaluated = false;
      _lastActionWasUnary = false;
    }
  }

  void _evaluate() {
    if (_hasError || _expression.isEmpty) {
      return;
    }
    try {
      final value = _ExpressionParser(_expression).parse();
      if (!value.isFinite) {
        throw const FormatException('Result is not finite');
      }
      _result = _formatNumber(value);
      _hasEvaluated = true;
      _lastActionWasUnary = false;
    } on FormatException {
      _result = 'Error';
      _hasError = true;
      _hasEvaluated = false;
      _lastActionWasUnary = false;
    }
  }

  double _parseResult() {
    return double.parse(_result);
  }

  int _currentNumberStart() {
    return _findCurrentNumberStart(_expression);
  }

  int _currentOperandStart() {
    return _findCurrentOperandStart(_expression);
  }

  int _findCurrentOperandStart(String expression) {
    if (expression.endsWith('!')) {
      return _findCurrentOperandStart(
        expression.substring(0, expression.length - 1),
      );
    }

    if (expression.endsWith(')')) {
      var depth = 0;
      var openingParenthesis = -1;
      for (var index = expression.length - 1; index >= 0; index--) {
        if (expression[index] == ')') {
          depth++;
        } else if (expression[index] == '(') {
          depth--;
          if (depth == 0) {
            openingParenthesis = index;
            break;
          }
        }
      }

      if (openingParenthesis >= 0) {
        var start = openingParenthesis;
        final prefix = expression.substring(0, openingParenthesis);
        if (prefix.endsWith('sin') || prefix.endsWith('cos')) {
          start -= 3;
        }
        if (start > 0 &&
            expression[start - 1] == '-' &&
            (start == 1 || _operatorKeys.contains(expression[start - 2]))) {
          start--;
        }
        return start;
      }
    }

    return _findCurrentNumberStart(expression);
  }

  int _findCurrentNumberStart(String expression) {
    var index = expression.length - 1;
    while (index >= 0 && RegExp(r'[0-9.]').hasMatch(expression[index])) {
      index--;
    }
    if (index >= 0 &&
        expression[index] == '-' &&
        (index == 0 || _operatorKeys.contains(expression[index - 1]))) {
      index--;
    }
    return index + 1;
  }

  String _formatNumber(double value) {
    if (value == 0) {
      return '0';
    }
    final parts = value.toStringAsPrecision(12).split('e');
    var mantissa = parts.first;
    if (mantissa.contains('.')) {
      mantissa = mantissa.replaceFirst(RegExp(r'0+$'), '');
      mantissa = mantissa.replaceFirst(RegExp(r'\.$'), '');
    }
    return parts.length == 1 ? mantissa : '${mantissa}e${parts.last}';
  }

  Widget _buildKey(String label, double size) {
    final isUtility = {'C', '±', '%'}.contains(label);
    final isOperator =
        _operatorKeys.contains(label) ||
        label == '=' ||
        {'sin', 'cos', '!'}.contains(label);
    final backgroundColor = isOperator
        ? const Color(0xFFFF9F0A)
        : isUtility
        ? const Color(0xFF5C5C5F)
        : const Color(0xFF29292B);

    return SizedBox(
      width: size,
      height: size,
      child: ElevatedButton(
        key: ValueKey('key-$label'),
        onPressed: () => _onKeyPressed(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(size * 0.22),
          ),
          padding: EdgeInsets.zero,
          elevation: 0,
        ),
        child: FittedBox(
          child: Text(
            label,
            style: TextStyle(fontSize: size * 0.4, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF171719),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Math expression',
                      style: TextStyle(color: Colors.white54, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      child: Text(
                        _expression.isEmpty
                            ? ' '
                            : _expression
                                  .replaceAll('+', ' + ')
                                  .replaceAll('-', ' - ')
                                  .replaceAll('×', ' × ')
                                  .replaceAll('÷', ' ÷ '),
                        key: const ValueKey('expression-display'),
                        style: const TextStyle(
                          fontSize: 26,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _result,
                    key: const ValueKey('result-display'),
                    style: const TextStyle(
                      fontSize: 64,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 10.0;
                    final widthSize = (constraints.maxWidth - spacing * 3) / 4;
                    final verticalGaps = _keyRows.length - 1;
                    final heightSize =
                        (constraints.maxHeight - spacing * verticalGaps) /
                        _keyRows.length;
                    final size =
                        (widthSize < heightSize ? widthSize : heightSize)
                            .clamp(0.0, double.infinity)
                            .toDouble();

                    return Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        for (final row in _keyRows)
                          SizedBox(
                            height: size,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (
                                  var index = 0;
                                  index < row.length;
                                  index++
                                ) ...[
                                  if (index > 0) const SizedBox(width: spacing),
                                  _buildKey(row[index], size),
                                ],
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpressionParser {
  _ExpressionParser(String expression)
    : _expression = expression.replaceAll('×', '*').replaceAll('÷', '/');

  final String _expression;
  int _position = 0;

  double parse() {
    final result = _parseExpression();
    if (_position != _expression.length) {
      throw const FormatException('Unexpected input');
    }
    return result;
  }

  double _parseExpression() {
    var value = _parseTerm();
    while (_match('+') || _match('-')) {
      final operator = _expression[_position++];
      final right = _parseTerm();
      value = operator == '+' ? value + right : value - right;
    }
    return value;
  }

  double _parseTerm() {
    var value = _parseFactor();
    while (_match('*') || _match('/') || _match('%')) {
      final operator = _expression[_position++];
      final right = _parseFactor();
      if ((operator == '/' || operator == '%') && right == 0) {
        throw const FormatException('Cannot divide by zero');
      }
      value = switch (operator) {
        '*' => value * right,
        _ => value / right,
      };
    }
    return value;
  }

  double _parseFactor() {
    if (_match('+')) {
      _position++;
      return _parseFactor();
    }
    if (_match('-')) {
      _position++;
      return -_parseFactor();
    }
    var value = _parsePrimary();
    while (_match('!')) {
      _position++;
      value = _factorial(value);
    }
    return value;
  }

  double _parsePrimary() {
    if (_startsWith('sin') || _startsWith('cos')) {
      final function = _startsWith('sin') ? 'sin' : 'cos';
      _position += 3;
      if (!_match('(')) {
        throw const FormatException('Expected an opening parenthesis');
      }
      _position++;
      final argument = _parseExpression();
      if (!_match(')')) {
        throw const FormatException('Expected a closing parenthesis');
      }
      _position++;
      return function == 'sin' ? math.sin(argument) : math.cos(argument);
    }

    if (_match('(')) {
      _position++;
      final value = _parseExpression();
      if (!_match(')')) {
        throw const FormatException('Expected a closing parenthesis');
      }
      _position++;
      return value;
    }

    return _parseNumber();
  }

  double _parseNumber() {
    final start = _position;
    var decimalPoints = 0;
    while (_position < _expression.length) {
      final character = _expression[_position];
      if (character == '.') {
        decimalPoints++;
        if (decimalPoints > 1) {
          throw const FormatException('Invalid number');
        }
        _position++;
      } else if (character.codeUnitAt(0) >= 48 &&
          character.codeUnitAt(0) <= 57) {
        _position++;
      } else {
        break;
      }
    }
    if (start == _position || _expression.substring(start, _position) == '.') {
      throw const FormatException('Expected a number');
    }
    return double.parse(_expression.substring(start, _position));
  }

  bool _match(String character) {
    return _position < _expression.length &&
        _expression[_position] == character;
  }

  bool _startsWith(String value) {
    return _expression.startsWith(value, _position);
  }
}

double _factorial(double value) {
  if (!value.isFinite || value < 0 || value != value.truncateToDouble()) {
    throw const FormatException('Factorial requires a nonnegative integer');
  }

  var result = 1.0;
  for (var factor = 2; factor <= value; factor++) {
    result *= factor;
    if (!result.isFinite) {
      throw const FormatException('Factorial result is too large');
    }
  }
  return result;
}
