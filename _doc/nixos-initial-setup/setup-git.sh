nix-shell -p git --run "git config --global user.email 601397+paulboco@users.noreply.github.com && git config --global user.name paulboco && git clone https://github.com/paulboco/nixos ~/nixos"

cd ~/nixos
cp /etc/nixos/hardware-configuration.nix hardware-configuration.nix
sudo mv /etc/nixos /etc/nixos.bak
sudo ln -s ~/nixos /etc/nixos
ls -la ~/nixos

echo "Setup complete. Ready to rebuild."
