namespace SnakeGame_C_Sharp;

/// <summary>
/// Pure game simulation: snake movement, 2-slot input queue, food, particles, and collisions.
/// </summary>
internal sealed class SnakeWorld
{
    private readonly Random _rng = new();
    private readonly List<SnakeSegment> _tail = [];
    private readonly List<Particle> _particles = [];
    private readonly List<FloatingText> _popups = [];
    private readonly Direction[] _inputQueue = new Direction[2];

    private int _inputCount;
    private SnakeSegment _head;
    private FoodPoint _fruit;
    private FoodPoint _bonusFruit;
    private bool _bonusActive;
    private float _bonusTimer;
    private float _bonusSpawnTimer;

    private Direction _dir;
    private float _moveTimer;
    private float _shakeTimer;
    private float _elapsedTime;

    public GameMode Mode { get; private set; }
    public int Score { get; private set; }
    public bool IsGameOver { get; private set; }
    public bool IsVictory { get; private set; }

    public SnakeSegment Head => _head;
    public IReadOnlyList<SnakeSegment> Tail => _tail;
    public FoodPoint Fruit => _fruit;
    public FoodPoint BonusFruit => _bonusFruit;
    public bool IsBonusActive => _bonusActive;
    public float BonusTimer => _bonusTimer;
    public float ShakeTimer => _shakeTimer;
    public float ElapsedTime => _elapsedTime;
    public IReadOnlyList<Particle> Particles => _particles;
    public IReadOnlyList<FloatingText> Popups => _popups;

    public SnakeWorld()
    {
        Reset(GameMode.Wrap);
    }

    public void Reset(GameMode mode)
    {
        Mode = mode;
        IsGameOver = false;
        IsVictory = false;
        _dir = Direction.Stop;
        _inputCount = 0;
        Score = 0;
        _moveTimer = 0.0f;
        _shakeTimer = 0.0f;
        _elapsedTime = 0.0f;

        _head = new SnakeSegment(GameConstants.CellCount / 2, GameConstants.CellCount / 2, Direction.Stop);
        _tail.Clear();
        _tail.Add(new SnakeSegment(_head.X, _head.Y + 1, Direction.Up));

        _bonusActive = false;
        _bonusTimer = 0.0f;
        _bonusSpawnTimer = _rng.Next(GameConstants.BonusMinDelaySec, GameConstants.BonusMaxDelaySec + 1);

        _particles.Clear();
        _popups.Clear();

        if (!TrySpawnOnFreeCell(out _fruit, null))
        {
            IsVictory = true;
        }
    }

    public void QueueDirection(Direction next)
    {
        if (next == Direction.Stop || IsGameOver || IsVictory) return;
        if (_inputCount >= _inputQueue.Length) return;

        Direction referenceDir = _inputCount > 0 ? _inputQueue[_inputCount - 1] : _dir;

        // Tail starts directly below the head at (head.X, head.Y + 1), so disallow Down on first move.
        if (referenceDir == Direction.Stop && next == Direction.Down) return;
        if (next == referenceDir || IsOpposite(next, referenceDir)) return;

        _inputQueue[_inputCount++] = next;
    }

    public float MoveInterval =>
        MathF.Max(GameConstants.MinMoveInterval, GameConstants.BaseMoveInterval - Score * GameConstants.SpeedStepPerPoint);

    public float SpeedPercent
    {
        get
        {
            float t = 1.0f - (MoveInterval - GameConstants.MinMoveInterval) /
                             (GameConstants.BaseMoveInterval - GameConstants.MinMoveInterval);
            return Math.Clamp(t * 100.0f, 0.0f, 100.0f);
        }
    }

    public void Update(float dt, out StepEvents events)
    {
        events = default;
        _elapsedTime += dt;

        if (_shakeTimer > 0.0f)
        {
            _shakeTimer = MathF.Max(0.0f, _shakeTimer - dt);
        }

        for (int i = _particles.Count - 1; i >= 0; --i)
        {
            Particle p = _particles[i];
            p.X += p.Vx * dt;
            p.Y += p.Vy * dt;
            p.Vx *= 0.94f;
            p.Vy *= 0.94f;
            p.Life -= dt;
            if (p.Life <= 0.0f) _particles.RemoveAt(i);
            else _particles[i] = p;
        }

        for (int i = _popups.Count - 1; i >= 0; --i)
        {
            FloatingText ft = _popups[i];
            ft.Y -= 28.0f * dt;
            ft.Life -= dt;
            if (ft.Life <= 0.0f) _popups.RemoveAt(i);
            else _popups[i] = ft;
        }

        if (IsGameOver || IsVictory) return;
        if (_dir == Direction.Stop && _inputCount == 0) return;

        if (_dir != Direction.Stop)
        {
            if (!_bonusActive)
            {
                _bonusSpawnTimer -= dt;
                if (_bonusSpawnTimer <= 0.0f)
                {
                    if (TrySpawnOnFreeCell(out _bonusFruit, _fruit))
                    {
                        _bonusActive = true;
                        _bonusTimer = GameConstants.BonusLifetimeSec;
                    }
                    else
                    {
                        _bonusSpawnTimer = _rng.Next(GameConstants.BonusMinDelaySec, GameConstants.BonusMaxDelaySec + 1);
                    }
                }
            }
            else
            {
                _bonusTimer -= dt;
                if (_bonusTimer <= 0.0f)
                {
                    _bonusActive = false;
                    _bonusSpawnTimer = _rng.Next(GameConstants.BonusMinDelaySec, GameConstants.BonusMaxDelaySec + 1);
                }
            }
        }

        _moveTimer += dt;
        if (_dir != Direction.Stop && _moveTimer < MoveInterval) return;
        _moveTimer = 0.0f;

        if (_inputCount > 0)
        {
            _dir = _inputQueue[0];
            for (int i = 1; i < _inputCount; ++i)
            {
                _inputQueue[i - 1] = _inputQueue[i];
            }
            --_inputCount;
        }

        if (_dir == Direction.Stop) return;

        int nextX = _head.X;
        int nextY = _head.Y;
        switch (_dir)
        {
            case Direction.Left: nextX--; break;
            case Direction.Right: nextX++; break;
            case Direction.Up: nextY--; break;
            case Direction.Down: nextY++; break;
        }

        if (Mode == GameMode.Wrap)
        {
            if (nextX < 0) nextX = GameConstants.CellCount - 1;
            else if (nextX >= GameConstants.CellCount) nextX = 0;
            if (nextY < 0) nextY = GameConstants.CellCount - 1;
            else if (nextY >= GameConstants.CellCount) nextY = 0;
        }
        else
        {
            if (nextX < 0 || nextX >= GameConstants.CellCount || nextY < 0 || nextY >= GameConstants.CellCount)
            {
                IsGameOver = true;
                _shakeTimer = 0.28f;
                events.Crashed = true;
                SpawnBurst(_head.X, _head.Y, 235, 70, 70, 18);
                return;
            }
        }

        bool ateFruit = nextX == _fruit.X && nextY == _fruit.Y;
        bool ateBonus = _bonusActive && nextX == _bonusFruit.X && nextY == _bonusFruit.Y;
        bool growing = ateFruit || ateBonus;

        // Shift tail first so non-growing movement cleanly vacates the tail tip before self-collision check.
        _head.Dir = _dir;
        SnakeSegment prevTailEnd = _tail.Count > 0 ? _tail[^1] : _head;
        SnakeSegment carry = _head;
        for (int i = 0; i < _tail.Count; ++i)
        {
            (_tail[i], carry) = (carry, _tail[i]);
        }
        if (growing)
        {
            _tail.Add(prevTailEnd);
        }

        _head.X = nextX;
        _head.Y = nextY;

        foreach (SnakeSegment seg in _tail)
        {
            if (seg.X == _head.X && seg.Y == _head.Y)
            {
                IsGameOver = true;
                _shakeTimer = 0.28f;
                events.Crashed = true;
                SpawnBurst(_head.X, _head.Y, 235, 70, 70, 18);
                return;
            }
        }

        if (ateFruit)
        {
            Score += GameConstants.RegularFruitPoints;
            events.AteFruit = true;
            SpawnBurst(_fruit.X, _fruit.Y, 230, 55, 65, 14);
            SpawnPopup(_fruit.X, _fruit.Y, GameConstants.RegularFruitPoints, false);

            if (!TrySpawnOnFreeCell(out _fruit, _bonusActive ? _bonusFruit : null))
            {
                IsVictory = true;
                events.Won = true;
                return;
            }
        }

        if (ateBonus)
        {
            Score += GameConstants.BonusFruitPoints;
            events.AteBonus = true;
            _bonusActive = false;
            _bonusSpawnTimer = _rng.Next(GameConstants.BonusMinDelaySec, GameConstants.BonusMaxDelaySec + 1);
            SpawnBurst(_bonusFruit.X, _bonusFruit.Y, 255, 210, 60, 22);
            SpawnPopup(_bonusFruit.X, _bonusFruit.Y, GameConstants.BonusFruitPoints, true);
        }
    }

    private static bool IsOpposite(Direction a, Direction b) =>
        (a == Direction.Left && b == Direction.Right) ||
        (a == Direction.Right && b == Direction.Left) ||
        (a == Direction.Up && b == Direction.Down) ||
        (a == Direction.Down && b == Direction.Up);

    private bool TrySpawnOnFreeCell(out FoodPoint point, FoodPoint? excludeExtra)
    {
        List<FoodPoint> freeCells = new(GameConstants.CellCount * GameConstants.CellCount);
        for (int y = 0; y < GameConstants.CellCount; ++y)
        {
            for (int x = 0; x < GameConstants.CellCount; ++x)
            {
                if (_head.X == x && _head.Y == y) continue;
                if (excludeExtra.HasValue && excludeExtra.Value.X == x && excludeExtra.Value.Y == y) continue;

                bool occupied = false;
                foreach (SnakeSegment seg in _tail)
                {
                    if (seg.X == x && seg.Y == y)
                    {
                        occupied = true;
                        break;
                    }
                }
                if (!occupied)
                {
                    freeCells.Add(new FoodPoint(x, y));
                }
            }
        }

        if (freeCells.Count == 0)
        {
            point = default;
            return false;
        }

        point = freeCells[_rng.Next(freeCells.Count)];
        return true;
    }

    private void SpawnBurst(int cellX, int cellY, byte r, byte g, byte b, int count)
    {
        float cx = (cellX + 0.5f) * GameConstants.CellSize;
        float cy = (cellY + 0.5f) * GameConstants.CellSize;
        for (int i = 0; i < count; ++i)
        {
            float ang = (float)(_rng.NextDouble() * Math.PI * 2.0);
            float spd = 45.0f + (float)_rng.NextDouble() * 100.0f;
            float life = 0.28f + (float)_rng.NextDouble() * 0.24f;
            float rad = 2.2f + (float)_rng.NextDouble() * 2.3f;
            _particles.Add(new Particle
            {
                X = cx,
                Y = cy,
                Vx = MathF.Cos(ang) * spd,
                Vy = MathF.Sin(ang) * spd,
                Life = life,
                MaxLife = life,
                Radius = rad,
                R = r,
                G = g,
                B = b
            });
        }
    }

    private void SpawnPopup(int cellX, int cellY, int points, bool isBonus)
    {
        _popups.Add(new FloatingText
        {
            X = (cellX + 0.5f) * GameConstants.CellSize,
            Y = cellY * GameConstants.CellSize,
            Life = 0.75f,
            MaxLife = 0.75f,
            Points = points,
            IsBonus = isBonus
        });
    }
}
