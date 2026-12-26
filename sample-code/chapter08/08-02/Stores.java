interface Store {
    void save(String id, String value);
    Optional<String> load(String id);
}

class MemoryStore implements Store {
    private final Map<String, String> data = new HashMap<>();

    public void save(String id, String value) { data.put(id, value); }

    public Optional<String> load(String id) {
        return Optional.ofNullable(data.get(id));
    }
}

class NullStore implements Store {
    public void save(String id, String value) {}

    public Optional<String> load(String id) { return Optional.empty(); }
}

void main() {
    for (Store store : List.of(new MemoryStore(), new NullStore())) {
        store.save("lunch", "寿司");
        IO.println(store.load("lunch"));
    }
}
