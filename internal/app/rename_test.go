package app

import (
	"context"
	"os"
	"path/filepath"
	"testing"

	"maunium.net/go/mautrix/bridgev2"

	"onlysignal/internal/front"
)

// Until January 2027 the program was called only-signal. An update from it goes on with the
// same owner, accounts and groups.
func TestUpdatingFromTheOldName(t *testing.T) {
	r := newRig(t)
	r.connect()
	r.firstMessage()
	r.app.stopNetworks()
	r.app.Hub.Store.Close()
	dir := r.app.Config.DataDir
	if err := os.Rename(filepath.Join(dir, "onlysignal.db"), filepath.Join(dir, "only-signal.db")); err != nil {
		t.Fatal(err)
	}
	r.restart()
	r.signal.next(t, "listAccounts")
	if _, err := os.Stat(filepath.Join(dir, "only-signal.db")); !os.IsNotExist(err) {
		t.Errorf("the old file is still there: %v", err)
	}
	r.remote("anna", "m2", bridgev2.RemoteEventMessage, "", text("still there?"))
	if p := r.signal.next(t, "send").Params; p["message"] != "still there?" || p["groupId"] != "group-1" {
		t.Fatalf("send: %v", p)
	}
	// The engine refuses a database with another name inside, and all accounts are in there.
	var name string
	if err := r.net.br.DB.QueryRow(context.Background(), "SELECT owner FROM database_owner").Scan(&name); err != nil || name != "only-signal/whatsapp" {
		t.Errorf("databases from before the update would not open: %q, %v", name, err)
	}
}

func TestTheOldDatabaseAfterAPowerCut(t *testing.T) {
	r := newRig(t)
	r.connect()
	disk := t.TempDir()
	for _, end := range []string{"", "-wal"} {
		data, err := os.ReadFile(filepath.Join(r.app.Config.DataDir, "onlysignal.db"+end))
		if err == nil {
			err = os.WriteFile(filepath.Join(disk, "only-signal.db"+end), data, 0o600)
		}
		if err != nil {
			t.Fatal(err)
		}
	}
	// The second time, the power went out between the two files. The third time there is
	// nothing left to do, and an old file must not take the place of the new one.
	for i, before := range []func() error{
		func() error { return nil },
		func() error {
			return os.Rename(filepath.Join(disk, "onlysignal.db"), filepath.Join(disk, "only-signal.db"))
		},
		func() error { return os.WriteFile(filepath.Join(disk, "only-signal.db"), nil, 0o600) },
	} {
		if err := before(); err != nil {
			t.Fatal(err)
		}
		file, err := storeFile(disk)
		if err != nil {
			t.Fatal(err)
		}
		store, err := front.OpenStore(file)
		if err != nil {
			t.Fatal(err)
		}
		if got := store.Get(context.Background(), settingOwner); got != "owner" {
			t.Errorf("start %d: the owner is %q", i+1, got)
		}
		store.Close()
	}
}
